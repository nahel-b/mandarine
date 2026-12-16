import Foundation
import ImageIO
import MetalPerformanceShadersGraph

/// Modèle qui devine le sens d'une photo (EfficientNetV2-S de D. Barbosa, licence MIT) : il dit de combien de quarts de tour la tourner.
/// Le fichier ONNX est téléchargé à la demande (vérifié par SHA-256), lu par le petit lecteur ONNX intégré, puis exécuté sur le GPU.
enum OrientationModel {
    static let url = URL(string: "https://huggingface.co/DuarteBarbosa/deep-image-orientation-detection/resolve/9bc7687b9fd5152e220084ca23e13e7fa1daec38/orientation_model_v2_0.9882.onnx")!
    static let sha256 = "cffe911c1dff47fbfbbd90110aaab9c07134645c460d35b3ae8832079bea91ba"
    static let sizeText = "81 MB"

    static var file: URL { FaceModel.folder.appendingPathComponent("orientation_model_v2.onnx") }
    static var isInstalled: Bool { FileManager.default.fileExists(atPath: file.path) }

    static func download(progress: @escaping (Double) -> Void) async throws {
        let (tmp, resp) = try await Downloader.fetch(url, progress: progress)
        defer { try? FileManager.default.removeItem(at: tmp) }
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw MandarineError(L("The server answered with an error (\((resp as? HTTPURLResponse)?.statusCode ?? 0)).")) }
        guard try Downloader.sha256(of: tmp) == sha256 else { throw MandarineError(L("The downloaded model doesn't match its expected checksum — nothing was installed.")) }
        try FileManager.default.createDirectory(at: FaceModel.folder, withIntermediateDirectories: true)
        try? FileManager.default.removeItem(at: file)
        try FileManager.default.moveItem(at: tmp, to: file)
        OrientationDetector.reset()
    }

    static func remove() { try? FileManager.default.removeItem(at: file); OrientationDetector.reset() }
}

/// L'avis du modèle : tourner de `turns` quarts de tour (sens des aiguilles) pour remettre la photo droite.
struct OrientationGuess: Sendable { let turns: Int; let confidence: Float }

final class OrientationDetector: @unchecked Sendable {
    private static var shared: OrientationDetector?
    private static let lock = NSLock()
    static func reset() { lock.lock(); shared = nil; lock.unlock() }
    static func get() throws -> OrientationDetector {
        lock.lock(); defer { lock.unlock() }
        if let s = shared { return s }
        let s = try OrientationDetector(); shared = s; return s
    }

    private static let side = 384, resized = 416
    private let device: MPSGraphDevice
    private let queue: MTLCommandQueue
    private let graph: MPSGraph
    private let input: MPSGraphTensor
    private let output: MPSGraphTensor

    private init() throws {
        guard OrientationModel.isInstalled else { throw MandarineError(L("The orientation model isn't installed. Download it in Settings → Engines.")) }
        guard let dev = MTLCreateSystemDefaultDevice(), let q = dev.makeCommandQueue() else { throw MandarineError(L("No GPU available for this model.")) }
        device = MPSGraphDevice(mtlDevice: dev); queue = q
        let (nodes, tensors) = try ONNX.parse(try Data(contentsOf: OrientationModel.file))
        let graph = MPSGraph()

        func f32(_ a: [Float], _ shape: [Int]) -> MPSGraphTensor {
            graph.constant(a.withUnsafeBufferPointer { Data(buffer: $0) }, shape: shape.map(NSNumber.init), dataType: .float32)
        }
        func unexpected(_ what: String) -> Error { MandarineError(L("Unexpected orientation model (\(what)).")) }

        let inp = graph.placeholder(shape: [1, 3, NSNumber(value: Self.side), NSNumber(value: Self.side)], dataType: .float32, name: "input")
        input = inp
        var values: [String: MPSGraphTensor] = ["input": inp]
        var last = inp
        for n in nodes {
            let x = try n.inputs.map { name -> MPSGraphTensor? in values[name] }
            func arg(_ i: Int) throws -> MPSGraphTensor { guard i < x.count, let v = x[i] else { throw unexpected(n.op) }; return v }
            func weights(_ i: Int) throws -> ONNXTensor { guard i < n.inputs.count, let t = tensors[n.inputs[i]] else { throw unexpected(n.op) }; return t }
            let y: MPSGraphTensor
            switch n.op {
            case "Conv":
                let w = try weights(1)
                let strides = n.ints["strides"] ?? [1, 1], pads = n.ints["pads"] ?? [0, 0, 0, 0], group = n.ints["group"]?.first ?? 1
                let d = MPSGraphConvolution2DOpDescriptor(strideInX: strides[1], strideInY: strides[0], dilationRateInX: 1, dilationRateInY: 1, groups: group,
                                                          paddingLeft: pads[1], paddingRight: pads[3], paddingTop: pads[0], paddingBottom: pads[2],
                                                          paddingStyle: .explicit, dataLayout: .NCHW, weightsLayout: .OIHW)!
                var out = graph.convolution2D(try arg(0), weights: f32(w.floats, w.dims), descriptor: d, name: nil)
                if n.inputs.count > 2 { let b = try weights(2); out = graph.addition(out, f32(b.floats, [1, b.floats.count, 1, 1]), name: nil) }
                y = out
            case "Sigmoid": y = graph.sigmoid(with: try arg(0), name: nil)
            case "Mul": y = graph.multiplication(try arg(0), try arg(1), name: nil)
            case "Add": y = graph.addition(try arg(0), try arg(1), name: nil)
            case "GlobalAveragePool": y = graph.mean(of: try arg(0), axes: [2, 3], name: nil)
            case "Flatten": y = graph.reshape(try arg(0), shape: [1, -1], name: nil)
            case "Gemm":
                let w = try weights(1), b = try weights(2)                       // transB = 1 : poids [sortie, entrée]
                let wt = graph.transposeTensor(f32(w.floats, w.dims), dimension: 0, withDimension: 1, name: nil)
                y = graph.addition(graph.matrixMultiplication(primary: try arg(0), secondary: wt, name: nil), f32(b.floats, [1, b.floats.count]), name: nil)
            default: throw unexpected(n.op)
            }
            for o in n.outputs { values[o] = y }
            last = y
        }
        output = last
        self.graph = graph
    }

    /// La photo telle qu'on la voit (orientation appliquée, fond blanc), étirée en 416 × 416 puis recadrée au centre en 384 × 384, comme à l'entraînement.
    private static func pixels(_ url: URL) throws -> [Float] {
        guard let image = Uprighting.thumbnail(url, maxSide: 1024),
              let ctx = CGContext(data: nil, width: resized, height: resized, bitsPerComponent: 8, bytesPerRow: resized * 4,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue),
              let base = ctx.data else { throw MandarineError(L("Couldn't read this image.")) }
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: resized, height: resized))
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: resized, height: resized))
        let p = base.bindMemory(to: UInt8.self, capacity: resized * resized * 4)
        let mean: [Float] = [0.485, 0.456, 0.406], std: [Float] = [0.229, 0.224, 0.225]
        let margin = (resized - side) / 2
        var out = [Float](repeating: 0, count: 3 * side * side)
        for c in 0..<3 {
            for y in 0..<side {
                for x in 0..<side { out[c * side * side + y * side + x] = (Float(p[((y + margin) * resized + x + margin) * 4 + c]) / 255 - mean[c]) / std[c] }
            }
        }
        return out
    }

    private func probabilities(_ chw: [Float]) throws -> [Float] {
        let shape: [NSNumber] = [1, 3, NSNumber(value: Self.side), NSNumber(value: Self.side)]
        let data = MPSGraphTensorData(device: device, data: chw.withUnsafeBufferPointer { Data(buffer: $0) }, shape: shape, dataType: .float32)
        let result = graph.run(with: queue, feeds: [input: data], targetTensors: [output], targetOperations: nil)
        guard let out = result[output] else { throw MandarineError(L("The orientation model produced no result.")) }
        var v = [Float](repeating: 0, count: 4)
        out.mpsndarray().readBytes(&v, strideBytes: nil)
        let top = v.max() ?? 0, e = v.map { exp($0 - top) }, sum = e.reduce(0, +)
        return e.map { $0 / sum }
    }

    /// L'image carrée tournée d'un quart de tour (sens des aiguilles).
    private static func turned(_ chw: [Float]) -> [Float] {
        var out = chw
        for c in 0..<3 {
            for y in 0..<side {
                for x in 0..<side { out[c * side * side + y * side + x] = chw[c * side * side + (side - 1 - x) * side + y] }
            }
        }
        return out
    }

    /// On montre la photo dans ses quatre sens et on fait la moyenne des réponses : plus sûr qu'un seul essai.
    func guess(_ url: URL) throws -> OrientationGuess {
        var chw = try Self.pixels(url)
        var total = [Float](repeating: 0, count: 4)
        for k in 0..<4 {
            // tournée de k quarts, la photo demande k quarts de moins pour être droite
            for (turns, p) in try probabilities(chw).enumerated() { total[(turns + k) % 4] += p / 4 }
            if k < 3 { chw = Self.turned(chw) }
        }
        let best = total.indices.max { total[$0] < total[$1] }!
        return OrientationGuess(turns: best, confidence: total[best])
    }
}
