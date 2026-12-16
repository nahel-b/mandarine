import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Remettre une photo droite sans la réencoder : seule l'information de sens du fichier (orientation EXIF) change.
enum Uprighting {
    static let exts: Set<String> = ["jpg", "jpeg", "png", "tif", "tiff", "heic", "heif"]
    static func handles(_ url: URL) -> Bool { exts.contains(url.pathExtension.lowercased()) }

    /// La photo telle qu'on la voit (orientation appliquée), en plus petit.
    static func thumbnail(_ url: URL, maxSide: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let index = CGImageSourceGetPrimaryImageIndex(source)
        _ = CGImageSourceCopyPropertiesAtIndex(source, index, nil)          // sans cette lecture, l'orientation d'un PNG est ignorée
        return CGImageSourceCreateThumbnailAtIndex(source, index, [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxSide] as CFDictionary)
    }

    static func orientation(_ url: URL) -> Int {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return 1 }
        let props = CGImageSourceCopyPropertiesAtIndex(source, CGImageSourceGetPrimaryImageIndex(source), nil) as? [CFString: Any]
        return props?[kCGImagePropertyOrientation] as? Int ?? 1
    }

    /// L'orientation EXIF obtenue en tournant encore de `turns` quarts de tour ce qu'on voit avec l'orientation `from`.
    static func turned(_ from: Int, by turns: Int) -> Int {
        let plain = [1, 6, 3, 8], mirrored = [2, 7, 4, 5]          // 0°, 90°, 180°, 270°
        let list = mirrored.contains(from) ? mirrored : plain
        return list[((list.firstIndex(of: from) ?? 0) + turns) % 4]
    }

    /// Fait une copie de la photo tournée de `turns` quarts de tour (sens des aiguilles).
    static func rotate(_ url: URL, turns: Int) throws -> URL {
        let failed = MandarineError(L("%@ couldn't be turned without re-encoding it.").replacingOccurrences(of: "%@", with: url.lastPathComponent))
        guard handles(url), let source = CGImageSourceCreateWithURL(url as CFURL, nil), let type = CGImageSourceGetType(source) else { throw failed }
        let wanted = turned(orientation(url), by: turns)
        let out = OutputNaming.sibling(of: url, suffix: " upright")
        guard let dest = CGImageDestinationCreateWithURL(out as CFURL, type, CGImageSourceGetCount(source), nil),
              CGImageDestinationCopyImageSource(dest, source, [kCGImageDestinationOrientation: wanted] as CFDictionary, nil),
              orientation(out) == wanted else {
            try? FileManager.default.removeItem(at: out)
            throw failed
        }
        return out
    }
}
