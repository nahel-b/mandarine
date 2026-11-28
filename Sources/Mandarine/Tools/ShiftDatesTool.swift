import SwiftUI

/// Décaler d'un coup la date de plusieurs photos : d'une durée, ou en donnant la vraie date d'une seule d'entre elles (les autres suivent).
struct ShiftDatesTool: View {
    let urls: [URL]
    let close: () -> Void

    private enum Mode: Hashable { case offset, reference }
    private struct Row: Identifiable { let id: Int; let url: URL; let date: Date?; let fromPhoto: Bool }

    @State private var rows: [Row] = []
    @State private var loading = true
    @State private var mode = Mode.offset
    @State private var sign = 1
    @State private var days = 0
    @State private var hours = 0
    @State private var minutes = 0
    @State private var reference = 0
    @State private var corrected = Date()

    private var offset: TimeInterval {
        if mode == .offset { return Double(sign * (days * 86400 + hours * 3600 + minutes * 60)) }
        guard let old = rows.first(where: { $0.id == reference })?.date else { return 0 }
        return (corrected.timeIntervalSince(old) / 60).rounded(.towardZero) * 60          // à la minute : les secondes de chaque photo sont gardées
    }

    private static let shown: DateFormatter = {
        let f = DateFormatter()
        f.calendar = PhotoDates.calendar; f.timeZone = PhotoDates.calendar.timeZone
        f.dateStyle = .medium; f.timeStyle = .medium
        f.locale = Locale.current
        return f
    }()

    var body: some View {
        ToolShell(title: L("Shift Dates"), close: close) {
            VStack(alignment: .leading, spacing: 12) {
                PillPicker(options: [(Mode.offset, "Shift by"), (.reference, "From one photo")], selection: $mode)
                if mode == .offset { offsetControls } else { referenceControls }
                Divider()
                preview
                if rows.contains(where: { !$0.fromPhoto }) {
                    Text(L("* No capture date in this photo: the file date is used.")).sectionLabel()
                }
                Text(L("The picture is not re-encoded: only the dates change.")).sectionLabel()
            }.frame(width: 480)
        } footer: {
            ReplaceButton(L("Shift")) { run() }.disabled(loading || offset == 0 || !rows.contains { $0.date != nil })
        }
        .task {
            let files = urls
            let read = await Task.detached {
                files.enumerated().map { i, u -> Row in
                    let d = PhotoDates.date(of: u)
                    return Row(id: i, url: u, date: d?.date, fromPhoto: d?.fromPhoto ?? false)
                }
            }.value
            rows = read.sorted { ($0.date ?? .distantFuture, $0.url.lastPathComponent) < ($1.date ?? .distantFuture, $1.url.lastPathComponent) }
            if let first = rows.first(where: { $0.date != nil }) { reference = first.id; corrected = first.date! }
            loading = false
            let demo = ProcessInfo.processInfo.environment["MANDARINE_DATEDEMO"]          // essais : « offset » ou « reference »
            if demo == "offset" { hours = 5 } else if demo == "reference" { mode = .reference; corrected = corrected.addingTimeInterval(-5 * 3600) }
        }
    }

    private var offsetControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            PillPicker(options: [(1, "Later +"), (-1, "Earlier −")], selection: $sign)
            HStack(spacing: 16) {
                number("days", $days, 0...36500)
                number("hours", $hours, 0...23)
                number("minutes", $minutes, 0...59)
            }
            HStack(spacing: 6) {
                Text(L("Time zone")).sectionLabel()
                ForEach([-5, -4, -1, 1, 4, 5], id: \.self) { h in
                    Button(h > 0 ? "+\(h) h" : "−\(-h) h") { sign = h > 0 ? 1 : -1; days = 0; hours = abs(h); minutes = 0 }.buttonStyle(PillButtonStyle())
                }
            }
        }
    }

    private func number(_ unit: String, _ value: Binding<Int>, _ range: ClosedRange<Int>) -> some View {
        HStack(spacing: 4) {
            TextField("", value: Binding(get: { value.wrappedValue }, set: { value.wrappedValue = min(max($0, range.lowerBound), range.upperBound) }), format: .number.grouping(.never))
                .textFieldStyle(.roundedBorder).frame(width: unit == "days" ? 58 : 42).multilineTextAlignment(.trailing)
            Stepper("", value: value, in: range).labelsHidden()
            Text(L(unit)).sectionLabel()
        }
    }

    private var referenceControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L("Photo")).sectionLabel()
                Picker("", selection: $reference) {
                    ForEach(rows.filter { $0.date != nil }) { Text($0.url.lastPathComponent).tag($0.id) }
                }.labelsHidden().frame(maxWidth: 260)
                    .onChange(of: reference) { id in if let d = rows.first(where: { $0.id == id })?.date { corrected = d } }
            }
            HStack {
                Text(L("Was really taken on")).sectionLabel()
                DatePicker("", selection: $corrected, displayedComponents: [.date, .hourAndMinute]).labelsHidden()
                    .environment(\.calendar, PhotoDates.calendar).environment(\.timeZone, PhotoDates.calendar.timeZone).frame(width: 175)
            }
            Text(L("All the other photos move by the same amount.")).sectionLabel()
        }
    }

    private var preview: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 4) {
                if loading { ProgressView().frame(maxWidth: .infinity).padding() }
                ForEach(rows) { r in
                    HStack(spacing: 8) {
                        Text(r.url.lastPathComponent).font(.system(size: 12, weight: .medium)).lineLimit(1).truncationMode(.middle).frame(width: 130, alignment: .leading)
                        if let d = r.date {
                            Text(Self.shown.string(from: d) + (r.fromPhoto ? "" : " *")).font(.system(size: 11)).foregroundStyle(Theme.muted).frame(maxWidth: .infinity, alignment: .trailing).lineLimit(1)
                            Image(systemName: "arrow.right").font(.system(size: 9)).foregroundStyle(Theme.muted)
                            Text(Self.shown.string(from: d.addingTimeInterval(offset))).font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(offset == 0 ? Theme.muted : Theme.orange).frame(maxWidth: .infinity, alignment: .leading).lineLimit(1)
                        } else {
                            Text(L("No date")).sectionLabel().frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }.padding(.trailing, 8)
        }.frame(height: 170)
    }

    private func run() {
        let files = rows.filter { $0.date != nil }.map(\.url), delta = offset
        close()
        Dispatcher.job(L("Shifting dates…"), light: true, count: files.count, replaces: files) { progress in
            let batch = Batch(total: files.count)
            for (i, f) in files.enumerated() {
                try Task.checkCancellation()
                try await batch.run(f) { [try await Task.detached { try PhotoDates.shift(f, by: delta) }.value] }
                progress(Double(i + 1) / Double(files.count))
            }
            return try batch.finish()
        }
    }
}
