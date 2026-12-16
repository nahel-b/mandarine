import SwiftUI

/// Redresser des photos couchées ou à l'envers : le modèle propose, on vérifie « avant → après », puis on valide.
struct AutoRotateTool: View {
    let urls: [URL]
    let close: () -> Void

    private enum Phase: Equatable { case needModel, downloading(Double), scanning(Int), ready, failed(String) }
    private struct Item: Identifiable {
        let id: Int; let url: URL; let image: CGImage
        let sure: Bool
        var turns: Int          // quarts de tour proposés, puis choisis
        var on: Bool
        let listed: Bool        // à montrer d'office : le modèle pense qu'elle est mal tournée
    }
    /// En dessous, le modèle hésite : la photo n'est pas cochée d'office.
    private static let sureAbove: Float = 0.75

    @State private var phase = Phase.scanning(0)
    @State private var items: [Item] = []
    @State private var showAll = false
    @State private var skipped = 0

    private var chosen: [Item] { items.filter { $0.on && $0.turns != 0 } }

    var body: some View {
        ToolShell(title: L("Straighten Photos"), close: close) {
            VStack(spacing: 10) { content }.frame(width: 480)
        } footer: {
            ReplaceButton(chosen.count == 1 ? L("Turn 1 photo") : L("Turn \(chosen.count) photos")) { run() }.disabled(phase != .ready || chosen.isEmpty)
        }
        .task { await begin() }
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .needModel:
            VStack(spacing: 10) {
                Image(systemName: "arrow.up.square").font(.system(size: 30)).foregroundStyle(Theme.muted)
                Text(L("Straightening photos needs an AI model (\(OrientationModel.sizeText)), downloaded once from Hugging Face. Everything then runs on this Mac."))
                    .sectionLabel().multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                Button(L("Download model (\(OrientationModel.sizeText))")) { Task { await download() } }.buttonStyle(PillButtonStyle())
            }.padding(.vertical, 10)
        case .downloading(let p):
            VStack(spacing: 8) {
                ProgressView(value: p).frame(width: 240)
                Text(L("Downloading the model… \(Int(p * 100))%")).sectionLabel()
            }.padding(.vertical, 24)
        case .scanning(let done):
            VStack(spacing: 8) {
                ProgressView(value: Double(done) / Double(max(urls.count, 1))).frame(width: 240)
                Text(L("Looking at photo \(min(done + 1, urls.count)) of \(urls.count)")).sectionLabel()
            }.padding(.vertical, 24)
        case .failed(let m):
            Text(L(m)).sectionLabel().foregroundStyle(.red).fixedSize(horizontal: false, vertical: true).padding(.vertical, 10)
        case .ready:
            review
        }
    }

    @ViewBuilder private var review: some View {
        let listed = items.filter { showAll || $0.listed }
        if items.filter(\.listed).isEmpty {
            Text(L("No photo seems to need turning.")).font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.text).padding(.top, 8)
        } else {
            Text(L("Check the result. Click a picture to turn it again; untick the ones to leave as they are.")).sectionLabel()
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        }
        if !listed.isEmpty {
            ScrollView {
                LazyVGrid(columns: [GridItem(.fixed(232), spacing: 8), GridItem(.fixed(232), spacing: 8)], spacing: 8) {
                    ForEach(listed) { tile($0) }
                }.padding(.vertical, 2)
            }.frame(height: min(CGFloat((listed.count + 1) / 2) * 128, 320))
        }
        HStack {
            Toggle(L("Show every photo"), isOn: $showAll).toggleStyle(.checkbox).font(.system(size: 12))
            Spacer()
            Text(L("\(chosen.count) to turn out of \(items.count)")).font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.text)
        }
        if skipped > 0 { Text(L("Left out: \(skipped) (only JPEG, HEIC, TIFF and PNG can be turned without re-encoding).")).sectionLabel().fixedSize(horizontal: false, vertical: true) }
        Text(L("Nothing is re-encoded: only the direction of the photo changes.")).sectionLabel()
    }

    private func tile(_ item: Item) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                thumb(item.image, turns: 0).opacity(0.55)
                Image(systemName: "arrow.right").font(.system(size: 9)).foregroundStyle(Theme.muted)
                Button { update(item.id) { $0.turns = ($0.turns + 1) % 4; $0.on = $0.turns != 0 } } label: {
                    thumb(item.image, turns: item.on ? item.turns : 0)
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(item.on && item.turns != 0 ? Theme.orange : .clear, lineWidth: 2))
                }.buttonStyle(WiiPlainButtonStyle())
            }
            HStack(spacing: 4) {
                Toggle("", isOn: Binding(get: { item.on && item.turns != 0 }, set: { v in update(item.id) { $0.on = v; if v && $0.turns == 0 { $0.turns = 1 } } }))
                    .toggleStyle(.checkbox).labelsHidden()
                Text(item.url.lastPathComponent).font(.system(size: 10)).lineLimit(1).truncationMode(.middle).foregroundStyle(Theme.text)
                if !item.sure { Text(L("not sure")).font(.system(size: 9, weight: .bold)).foregroundStyle(Theme.orange).fixedSize() }
            }
        }
        .frame(width: 232, height: 120)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.black.opacity(0.05)))
    }

    private func thumb(_ image: CGImage, turns: Int) -> some View {
        Image(decorative: image, scale: 1).resizable().scaledToFit().frame(width: 90, height: 90)
            .clipShape(RoundedRectangle(cornerRadius: 4)).rotationEffect(.degrees(Double(turns) * 90))
    }

    private func update(_ id: Int, _ change: (inout Item) -> Void) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        change(&items[i])
    }

    // MARK: Étapes

    private func begin() async {
        guard OrientationModel.isInstalled else { phase = .needModel; return }
        await scan()
    }

    private func download() async {
        phase = .downloading(0)
        do {
            try await OrientationModel.download { p in DispatchQueue.main.async { if case .downloading = phase { phase = .downloading(p) } } }
            await scan()
        } catch { phase = .failed(error.localizedDescription) }
    }

    private func scan() async {
        phase = .scanning(0)
        let files = urls.filter(Uprighting.handles)
        skipped = urls.count - files.count
        var found: [Item] = []
        do {
            for (i, url) in files.enumerated() {
                try Task.checkCancellation()
                let result = try await Task.detached { () -> (OrientationGuess, CGImage)? in
                    let detector = try OrientationDetector.get()
                    guard let small = Uprighting.thumbnail(url, maxSide: 220), let guess = try? detector.guess(url) else { return nil }
                    return (guess, small)
                }.value
                if let (guess, small) = result {
                    let sure = guess.confidence >= Self.sureAbove
                    found.append(Item(id: i, url: url, image: small, sure: sure, turns: guess.turns, on: sure && guess.turns != 0, listed: guess.turns != 0))
                } else { skipped += 1 }
                phase = .scanning(i + 1)
            }
            // les photos sûres d'abord
            items = found.sorted { ($0.listed ? 0 : 1, $0.sure ? 0 : 1, $0.id) < ($1.listed ? 0 : 1, $1.sure ? 0 : 1, $1.id) }
            phase = .ready
        } catch is CancellationError {
            return
        } catch { phase = .failed(error.localizedDescription) }
    }

    private func run() {
        let work = chosen.map { ($0.url, $0.turns) }
        close()
        Dispatcher.job(L("Turning photos…"), light: true, count: work.count, replaces: work.map(\.0)) { progress in
            let batch = Batch(total: work.count)
            for (i, (file, turns)) in work.enumerated() {
                try Task.checkCancellation()
                try await batch.run(file) { [try await Task.detached { try Uprighting.rotate(file, turns: turns) }.value] }
                progress(Double(i + 1) / Double(work.count))
            }
            return try batch.finish()
        }
    }
}
