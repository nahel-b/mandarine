import Foundation
import ImageIO
import zlib

/// Décale la date de prise de vue de photos (appareil mal réglé, fuseau horaire oublié) sans réencoder l'image.
/// Les dates EXIF et XMP sont du texte de longueur fixe : on les réécrit à leur place, tout le reste du fichier est identique à l'octet près.
enum PhotoDates {
    /// Une date EXIF n'a pas de fuseau : on la lit et on calcule en UTC, pour qu'un changement d'heure n'ajoute ou ne retire jamais une heure.
    static let calendar: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }()

    static func parse(_ text: String) -> Date? {
        let n = text.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        guard n.count >= 5, n[0] > 0, (1...12).contains(n[1]), (1...31).contains(n[2]) else { return nil }
        return calendar.date(from: DateComponents(year: n[0], month: n[1], day: n[2], hour: n[3], minute: n[4], second: n.count > 5 ? n[5] : 0))
    }

    private static func digits(_ date: Date) -> [String] {
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        return [String(format: "%04d", min(max(c.year!, 1), 9999))] + [c.month!, c.day!, c.hour!, c.minute!, c.second!].map { String(format: "%02d", $0) }
    }

    /// L'heure « de montre » locale d'un instant (date d'un fichier), exprimée comme une date EXIF, et l'inverse.
    static func wallClock(of instant: Date) -> Date { instant.addingTimeInterval(Double(TimeZone.current.secondsFromGMT(for: instant))) }
    static func instant(ofWallClock date: Date) -> Date {
        let first = date.addingTimeInterval(-Double(TimeZone.current.secondsFromGMT(for: date)))
        return date.addingTimeInterval(-Double(TimeZone.current.secondsFromGMT(for: first)))
    }

    /// La date de prise de vue inscrite dans la photo (nil s'il n'y en a pas).
    static func captureDate(_ url: URL) -> Date? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil), let p = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any] else { return nil }
        let exif = p[kCGImagePropertyExifDictionary] as? [CFString: Any], tiff = p[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
        let text = exif?[kCGImagePropertyExifDateTimeOriginal] as? String ?? exif?[kCGImagePropertyExifDateTimeDigitized] as? String ?? tiff?[kCGImagePropertyTIFFDateTime] as? String
        return text.flatMap(parse)
    }

    /// Date de départ d'une photo : celle de la prise de vue, sinon celle du fichier.
    static func date(of url: URL) -> (date: Date, fromPhoto: Bool)? {
        if let d = captureDate(url) { return (d, true) }
        let v = try? url.resourceValues(forKeys: [.creationDateKey, .contentModificationDateKey])
        return [v?.creationDate, v?.contentModificationDate].compactMap { $0 }.min().map { (wallClock(of: $0), false) }
    }

    /// Fait une copie de la photo avec ses dates décalées de `offset` secondes.
    static func shift(_ url: URL, by offset: TimeInterval) throws -> URL {
        guard let start = date(of: url) else { throw MandarineError(L("No date to shift in \(url.lastPathComponent).")) }
        var data = try Data(contentsOf: url)
        var changed = patch(&data, offset: offset)
        let target = start.date.addingTimeInterval(offset)
        let out = OutputNaming.sibling(of: url, suffix: " redated")
        // photo sans date de prise de vue : on en inscrit une (sans réencoder) quand le format le permet
        if !start.fromPhoto, addDate(target, to: url, output: out) { changed = [] }
        else {
            try FileManager.default.copyItem(at: url, to: out)          // sur un disque Mac, la copie ne prend pas de place en plus tant qu'elle ne change pas
            if !changed.isEmpty {
                let h = try FileHandle(forWritingTo: out)
                defer { try? h.close() }
                for r in changed { try h.seek(toOffset: UInt64(r.lowerBound)); try h.write(contentsOf: data.subdata(in: r)) }
            }
        }
        // la date vue par le Finder suit la prise de vue
        let file = instant(ofWallClock: target)
        try FileManager.default.setAttributes([.creationDate: file, .modificationDate: file], ofItemAtPath: out.path)
        // dernière vérification : la photo produite annonce bien la nouvelle date
        if start.fromPhoto, let now = captureDate(out), abs(now.timeIntervalSince(target)) > 1 {
            try? FileManager.default.removeItem(at: out)
            throw MandarineError(L("The date of \(url.lastPathComponent) could not be changed."))
        }
        return out
    }

    private static func addDate(_ date: Date, to url: URL, output: URL) -> Bool {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil), let type = CGImageSourceGetType(src),
              ["public.jpeg", "public.png", "public.tiff"].contains(type as String),
              let dest = CGImageDestinationCreateWithURL(output as CFURL, type, 1, nil) else { return false }
        let md = CGImageSourceCopyMetadataAtIndex(src, 0, nil).flatMap { CGImageMetadataCreateMutableCopy($0) } ?? CGImageMetadataCreateMutable()
        let d = digits(date), text = "\(d[0])-\(d[1])-\(d[2])T\(d[3]):\(d[4]):\(d[5])" as CFString          // forme XMP ; ImageIO l'écrit en forme EXIF dans le bloc EXIF
        CGImageMetadataSetValueMatchingImageProperty(md, kCGImagePropertyExifDictionary, kCGImagePropertyExifDateTimeOriginal, text)
        CGImageMetadataSetValueMatchingImageProperty(md, kCGImagePropertyExifDictionary, kCGImagePropertyExifDateTimeDigitized, text)
        CGImageMetadataSetValueMatchingImageProperty(md, kCGImagePropertyTIFFDictionary, kCGImagePropertyTIFFDateTime, text)
        var err: Unmanaged<CFError>?
        if CGImageDestinationCopyImageSource(dest, src, [kCGImageDestinationMetadata: md, kCGImageDestinationMergeMetadata: true] as CFDictionary, &err), captureDate(output) != nil { return true }
        _ = err?.takeRetainedValue()
        try? FileManager.default.removeItem(at: output)
        return false
    }

    // MARK: - Réécriture sur place

    /// Réécrit les dates dans `data` et rend les zones modifiées.
    static func patch(_ data: inout Data, offset: TimeInterval) -> [Range<Int>] {
        var bytes = [UInt8](data)
        var changed: [Range<Int>] = []
        patchEXIF(&bytes, offset: offset, changed: &changed)
        patchXMP(&bytes, offset: offset, changed: &changed)
        if !changed.isEmpty { fixPNGChecksums(&bytes, changed: &changed) }
        data = Data(bytes)
        return changed
    }

    /// Tous les blocs EXIF du fichier (JPEG, HEIC, TIFF, RAW, WebP, PNG, miniatures comprises) commencent par un en-tête TIFF.
    private static func patchEXIF(_ b: inout [UInt8], offset: TimeInterval, changed: inout [Range<Int>]) {
        var done = Set<Int>()          // positions déjà réécrites (deux annuaires peuvent désigner le même texte)
        var i = 0
        while i + 8 <= b.count {
            let little = b[i] == 0x49 && b[i + 1] == 0x49, big = b[i] == 0x4D && b[i + 1] == 0x4D
            guard little || big else { i += 1; continue }
            // « 42 », ou les variantes des RAW Panasonic (0x55) et Olympus (« RO », « RS »)
            let magic = little ? Int(b[i + 2]) | Int(b[i + 3]) << 8 : Int(b[i + 2]) << 8 | Int(b[i + 3])
            guard magic == 42 || (little && i == 0 && [0x55, 0x4F52, 0x5352].contains(magic)) else { i += 1; continue }
            walk(&b, base: i, little: little, offset: offset, done: &done, changed: &changed)
            i += 4
        }
    }

    private static func walk(_ b: inout [UInt8], base: Int, little: Bool, offset: TimeInterval, done: inout Set<Int>, changed: inout [Range<Int>]) {
        func u16(_ p: Int) -> Int? { p >= 0 && p + 2 <= b.count ? (little ? Int(b[p]) | Int(b[p + 1]) << 8 : Int(b[p]) << 8 | Int(b[p + 1])) : nil }
        func u32(_ p: Int) -> Int? { guard let a = u16(p), let c = u16(p + 2) else { return nil }; return little ? a | c << 16 : a << 16 | c }
        guard let first = u32(base + 4) else { return }
        var queue = [first], seen = Set<Int>()
        while let at = queue.popLast(), seen.count < 64 {
            let dir = base + at
            guard at >= 8, seen.insert(at).inserted, let n = u16(dir), n > 0, n < 1000, dir + 2 + n * 12 <= b.count else { continue }
            for k in 0..<n {
                let e = dir + 2 + k * 12
                guard let tag = u16(e), let type = u16(e + 2), let count = u32(e + 4), let value = u32(e + 8) else { continue }
                switch tag {
                case 0x0132, 0x9003, 0x9004:          // DateTime, DateTimeOriginal, DateTimeDigitized : « AAAA:MM:JJ HH:MM:SS »
                    let p = base + value
                    guard type == 2, count >= 19, p + 19 <= b.count, !done.contains(p), matches(b, at: p, "dddd?dd?dd?dd?dd?dd"),
                          let old = parse(String(decoding: b[p..<p + 19], as: UTF8.self)) else { continue }
                    let d = digits(old.addingTimeInterval(offset))
                    write(&b, d, at: [0, 5, 8, 11, 14, 17].map { p + $0 })
                    done.insert(p); changed.append(p..<p + 19)
                case 0x8769, 0x014A:                  // annuaire EXIF, sous-annuaires des RAW
                    if count == 1 { queue.append(value) }
                    else if count < 32 { for j in 0..<count { if let sub = u32(base + value + j * 4) { queue.append(sub) } } }
                default: break
                }
            }
            if let next = u32(dir + 2 + n * 12), next > 0 { queue.append(next) }
        }
    }

    /// Les mêmes dates répétées en XMP (Lightroom, certains téléphones) : « 2026-07-14T10:20:30 ». L'historique des retouches n'est pas touché.
    private static func patchXMP(_ b: inout [UInt8], offset: TimeInterval, changed: inout [Range<Int>]) {
        let data = Data(b)
        var done = Set<Int>()
        for name in ["exif:DateTimeOriginal", "exif:DateTimeDigitized", "xmp:CreateDate", "xmp:ModifyDate", "photoshop:DateCreated", "tiff:DateTime"] {
            var from = 0
            while from < data.count, let found = data.range(of: Data(name.utf8), in: from..<data.count) {
                from = found.upperBound
                // juste après le nom : ="date" (attribut) ou >date< (élément)
                var p = found.upperBound
                while p < min(found.upperBound + 4, b.count), !isDigit(b[p]) { p += 1 }
                guard p + 16 <= b.count, matches(b, at: p, "dddd-dd-ddTdd:dd"), !done.contains(p) else { continue }
                let seconds = p + 19 <= b.count && matches(b, at: p + 16, ":dd")
                let length = seconds ? 19 : 16
                guard let old = parse(String(decoding: b[p..<p + length], as: UTF8.self)) else { continue }
                let d = digits(old.addingTimeInterval(offset))
                write(&b, seconds ? d : Array(d.prefix(5)), at: [0, 5, 8, 11, 14, 17].map { p + $0 })
                done.insert(p); changed.append(p..<p + length)
            }
        }
    }

    private static func isDigit(_ c: UInt8) -> Bool { c >= 48 && c <= 57 }
    /// `d` : un chiffre ; `?` : n'importe quel séparateur ; tout autre caractère : lui-même.
    private static func matches(_ b: [UInt8], at p: Int, _ pattern: String) -> Bool {
        for (i, c) in pattern.utf8.enumerated() {
            let x = b[p + i]
            switch c {
            case UInt8(ascii: "d"): if !isDigit(x) { return false }
            case UInt8(ascii: "?"): if isDigit(x) { return false }
            default: if x != c { return false }
            }
        }
        return true
    }
    private static func write(_ b: inout [UInt8], _ parts: [String], at positions: [Int]) {
        for (text, p) in zip(parts, positions) { for (i, c) in text.utf8.enumerated() { b[p + i] = c } }
    }

    /// Un PNG signe chaque bloc : on recalcule la somme de ceux qu'on a modifiés, sinon l'image serait refusée.
    private static func fixPNGChecksums(_ b: inout [UInt8], changed: inout [Range<Int>]) {
        guard b.count > 8, Array(b[0..<8]) == [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A] else { return }
        var at = 8
        let edits = changed
        while at + 12 <= b.count {
            let length = b[at..<at + 4].reduce(0) { $0 << 8 | Int($1) }
            let end = at + 8 + length
            guard end + 4 <= b.count else { return }
            if edits.contains(where: { $0.lowerBound < end && $0.upperBound > at + 8 }) {
                let sum = b[(at + 4)..<end].withUnsafeBufferPointer { UInt32(crc32(0, $0.baseAddress, uInt($0.count))) }
                for i in 0..<4 { b[end + i] = UInt8(truncatingIfNeeded: sum >> (24 - 8 * i)) }
                changed.append(end..<end + 4)
            }
            at = end + 4
        }
    }
}
