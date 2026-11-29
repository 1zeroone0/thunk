import AppKit
import Foundation
import notify

// MARK: - Studio Mineral 3-Phase Palette (Dusk · Day · Blue hour) & Typography

enum Phase: String, CaseIterable {
    case dusk     = "dusk"
    case day      = "day"
    case bluehour = "bluehour"

    var label: String {
        switch self {
        case .dusk:     return "Dusk"
        case .day:      return "Day"
        case .bluehour: return "Blue hour"
        }
    }

    var isDark: Bool {
        self != .day
    }

    var next: Phase {
        switch self {
        case .dusk:     return .day
        case .day:      return .bluehour
        case .bluehour: return .dusk
        }
    }

    static func parse(_ raw: String) -> Phase? {
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: "_", with: "")
        switch s {
        case "dusk", "dark", "brown":           return .dusk
        case "day", "light", "paper":           return .day
        case "bluehour", "blue":                return .bluehour
        default:                                return nil
        }
    }
}

struct PhaseTokens {
    let phase: Phase
    let isDark: Bool
    let canvas: NSColor
    let surface: NSColor
    let surfaceSubtle: NSColor
    let surfaceRaised: NSColor
    let wellBg: NSColor
    let rowActive: NSColor
    let hover: NSColor
    let content: NSColor
    let contentSec: NSColor
    let meta: NSColor
    let strokeSubtle: NSColor
    let stroke: NSColor
    let accent: NSColor
    let danger: NSColor
    let warning: NSColor
    let success: NSColor
    let info: NSColor
    let ceramicSheen: NSColor
    let studioGlow: NSColor
    let shadowColor: NSColor
    let wellShadow: NSColor
    let accentWash: NSColor
    let dangerWash: NSColor
    let warningWash: NSColor
    let successWash: NSColor
    let infoWash: NSColor
}

enum Palette {
    static func hex(_ value: UInt32, alpha: CGFloat = 1.0) -> NSColor {
        let r = CGFloat((value >> 16) & 0xFF) / 255.0
        let g = CGFloat((value >> 8) & 0xFF) / 255.0
        let b = CGFloat(value & 0xFF) / 255.0
        return NSColor(srgbRed: r, green: g, blue: b, alpha: alpha)
    }

    // Calibrated W3C DTCG 2025.10 Studio Mineral tokens (from design/dist/tokens.css)
    static let duskTokens = PhaseTokens(
        phase: .dusk, isDark: true,
        canvas: hex(0x14100e), surface: hex(0x181310), surfaceSubtle: hex(0x1d1714), surfaceRaised: hex(0x231c18),
        wellBg: hex(0x110e0d), rowActive: hex(0x2b231e), hover: hex(0xede8df, alpha: 0.055),
        content: hex(0xede8df), contentSec: hex(0xb9afa2), meta: hex(0x988d7f),
        strokeSubtle: hex(0x2a221d), stroke: hex(0x392e27),
        accent: hex(0xbe4a28), danger: hex(0xc44a2a), warning: hex(0xb87d1c), success: hex(0x55873e), info: hex(0x3e76a0),
        ceramicSheen: hex(0xede8df, alpha: 0.065), studioGlow: hex(0xbe4a28, alpha: 0.14),
        shadowColor: hex(0x0d0c0b, alpha: 0.34), wellShadow: hex(0x0d0c0b, alpha: 0.44),
        accentWash: hex(0xbe4a28, alpha: 0.16), dangerWash: hex(0xc44a2a, alpha: 0.13),
        warningWash: hex(0xb87d1c, alpha: 0.12), successWash: hex(0x55873e, alpha: 0.14), infoWash: hex(0x3e76a0, alpha: 0.14)
    )

    static let dayTokens = PhaseTokens(
        phase: .day, isDark: false,
        canvas: hex(0xe9dcc7), surface: hex(0xf1e6d4), surfaceSubtle: hex(0xe2d3bc), surfaceRaised: hex(0xf7efe0),
        wellBg: hex(0xd9c9b1), rowActive: hex(0xebe0cc), hover: hex(0x1e1a16, alpha: 0.055),
        content: hex(0x1e1a16), contentSec: hex(0x50463c), meta: hex(0x63574a),
        strokeSubtle: hex(0xd7c7ae), stroke: hex(0xc3b095),
        accent: hex(0x965f0b), danger: hex(0x8f2812), warning: hex(0x915c0a), success: hex(0x36541c), info: hex(0x1f4d6e),
        ceramicSheen: hex(0xf7efe0, alpha: 0.85), studioGlow: hex(0x965f0b, alpha: 0.11),
        shadowColor: hex(0x1e1a16, alpha: 0.10), wellShadow: hex(0x1e1a16, alpha: 0.14),
        accentWash: hex(0x965f0b, alpha: 0.14), dangerWash: hex(0x8f2812, alpha: 0.10),
        warningWash: hex(0x915c0a, alpha: 0.11), successWash: hex(0x36541c, alpha: 0.11), infoWash: hex(0x1f4d6e, alpha: 0.11)
    )

    static let bluehourTokens = PhaseTokens(
        phase: .bluehour, isDark: true,
        canvas: hex(0x0a1216), surface: hex(0x0e171c), surfaceSubtle: hex(0x132027), surfaceRaised: hex(0x192a33),
        wellBg: hex(0x0a1013), rowActive: hex(0x203540), hover: hex(0xe8eeec, alpha: 0.055),
        content: hex(0xe8eeec), contentSec: hex(0xaac0c6), meta: hex(0x88a2aa),
        strokeSubtle: hex(0x1d2f39), stroke: hex(0x29404d),
        accent: hex(0x3f77a1), danger: hex(0xc44a2c), warning: hex(0xb37d1b), success: hex(0x4d804c), info: hex(0x417ca6),
        ceramicSheen: hex(0xe8eeec, alpha: 0.065), studioGlow: hex(0x3f77a1, alpha: 0.15),
        shadowColor: hex(0x090d0e, alpha: 0.36), wellShadow: hex(0x090d0e, alpha: 0.46),
        accentWash: hex(0x3f77a1, alpha: 0.17), dangerWash: hex(0xc44a2c, alpha: 0.13),
        warningWash: hex(0xb37d1b, alpha: 0.12), successWash: hex(0x4d804c, alpha: 0.14), infoWash: hex(0x417ca6, alpha: 0.14)
    )

    static var currentPhase: Phase = .dusk

    static var active: PhaseTokens {
        switch currentPhase {
        case .dusk:     return duskTokens
        case .day:      return dayTokens
        case .bluehour: return bluehourTokens
        }
    }

    static var canvas: NSColor        { active.canvas }
    static var surface: NSColor       { active.surface }
    static var surfaceSubtle: NSColor { active.surfaceSubtle }
    static var surfaceRaised: NSColor { active.surfaceRaised }
    static var wellBg: NSColor        { active.wellBg }
    static var rowActive: NSColor     { active.rowActive }
    static var rowEditing: NSColor    { active.wellBg }
    static var hoverTint: NSColor     { active.hover }
    static var content: NSColor       { active.content }
    static var contentSec: NSColor    { active.contentSec }
    static var meta: NSColor          { active.meta }
    static var strokeSubtle: NSColor  { active.strokeSubtle }
    static var stroke: NSColor        { active.stroke }
    static var accent: NSColor        { active.accent }
    static var ceramicSheen: NSColor  { active.ceramicSheen }
    static var studioGlow: NSColor    { active.studioGlow }
    static var shadowColor: NSColor   { active.shadowColor }
    static var wellShadow: NSColor    { active.wellShadow }

    // Closed 5-state semantic stem colors
    static var stemError: NSColor     { active.danger }
    static var stemBlocked: NSColor   { active.warning }
    static var stemWorking: NSColor   { active.info }
    static var stemDone: NSColor      { active.success }
    static var stemIdle: NSColor      { active.meta }
}

enum Typography {
    private static func pickFont(names: [String], size: CGFloat, fallback: NSFont) -> NSFont {
        for name in names {
            if let f = NSFont(name: name, size: size) {
                return f
            }
        }
        return fallback
    }

    static let brandWordmark = pickFont(
        names: ["Instrument Sans Medium", "InstrumentSans-Medium", "Instrument Sans SemiBold", "Inter Medium"],
        size: 17.5,
        fallback: .systemFont(ofSize: 17.5, weight: .semibold)
    )
    static let uiRegular = pickFont(
        names: ["Inter", "Inter-Regular", "Instrument Sans", "InstrumentSans-Regular"],
        size: 13.8,
        fallback: .systemFont(ofSize: 13.8, weight: .regular)
    )
    static let uiMedium = pickFont(
        names: ["Inter Medium", "Inter-Medium", "Instrument Sans Medium", "InstrumentSans-Medium"],
        size: 13.8,
        fallback: .systemFont(ofSize: 13.8, weight: .medium)
    )
    static let columnTitle = pickFont(
        names: ["Instrument Sans SemiBold", "InstrumentSans-SemiBold", "Instrument Sans Medium", "Inter SemiBold"],
        size: 16.5,
        fallback: .systemFont(ofSize: 16.5, weight: .semibold)
    )
    static let monoTiny = pickFont(
        names: ["CommitMono-Regular", "Commit Mono", "FiraCodeNerdFontMono-Regular", "FiraCodeNerdFont-Regular"],
        size: 10.8,
        fallback: .monospacedSystemFont(ofSize: 10.8, weight: .regular)
    )
    static let monoSmall = pickFont(
        names: ["CommitMono-Regular", "Commit Mono", "FiraCodeNerdFontMono-Regular", "FiraCodeNerdFont-Regular"],
        size: 11.5,
        fallback: .monospacedSystemFont(ofSize: 11.5, weight: .regular)
    )
    static let monoMedium = pickFont(
        names: ["CommitMono-Regular", "Commit Mono", "FiraCodeNerdFontMono-Regular", "FiraCodeNerdFont-Regular"],
        size: 12.5,
        fallback: .monospacedSystemFont(ofSize: 12.5, weight: .regular)
    )
    static let monoStem = pickFont(
        names: ["CommitMono-Regular", "Commit Mono", "FiraCodeNerdFontMono-Regular", "FiraCodeNerdFont-Regular"],
        size: 13.5,
        fallback: .monospacedSystemFont(ofSize: 13.5, weight: .medium)
    )
    static let railLabel = pickFont(
        names: ["Instrument Sans Medium", "InstrumentSans-Medium", "Inter Medium", "Inter-Medium"],
        size: 12.0,
        fallback: .systemFont(ofSize: 12.0, weight: .medium)
    )
}

// MARK: - Studio Mineral Vector Primitives (CoreGraphics)

enum MineralDraw {
    /// Draw the physical 5-state signal stem matching design/dist/grammar.css (.dg-stem / .dg-stem-mini)
    static func drawStem(_ stem: Stem, centeredIn rect: NSRect, mini: Bool = false) {
        let cx = rect.midX
        let cy = rect.midY
        switch stem {
        case .error:
            let w: CGFloat = mini ? 2.5 : 3.0
            let h: CGFloat = mini ? 12.0 : 15.0
            let top = cy - h / 2
            let dashH: CGFloat = mini ? 3.0 : 4.0
            let gap: CGFloat = mini ? 2.0 : 2.5
            Palette.stemError.setFill()
            var y = top
            while y < top + h {
                let segH = min(dashH, top + h - y)
                let p = NSBezierPath(roundedRect: NSRect(x: cx - w / 2, y: y, width: w, height: segH), xRadius: 1.0, yRadius: 1.0)
                p.fill()
                y += dashH + gap
            }
        case .blocked:
            let w: CGFloat = mini ? 2.5 : 3.0
            let h: CGFloat = mini ? 12.0 : 15.0
            Palette.stemBlocked.setFill()
            let p = NSBezierPath(roundedRect: NSRect(x: cx - w / 2, y: cy - h / 2, width: w, height: h), xRadius: 1.5, yRadius: 1.5)
            p.fill()
        case .working:
            let w: CGFloat = mini ? 2.5 : 3.0
            let h: CGFloat = mini ? 8.0 : 11.0
            Palette.stemWorking.setFill()
            let p = NSBezierPath(roundedRect: NSRect(x: cx - w / 2, y: cy - h / 2, width: w, height: h), xRadius: w / 2, yRadius: w / 2)
            p.fill()
        case .done:
            let d: CGFloat = mini ? 6.0 : 7.0
            Palette.stemDone.setFill()
            NSBezierPath(ovalIn: NSRect(x: cx - d / 2, y: cy - d / 2, width: d, height: d)).fill()
        case .idle:
            let d: CGFloat = mini ? 5.0 : 6.0
            Palette.stemIdle.withAlphaComponent(0.74).setFill()
            NSBezierPath(ovalIn: NSRect(x: cx - d / 2, y: cy - d / 2, width: d, height: d)).fill()
        }
    }

    /// Subtle 1pt top-edge ceramic sheen highlight inside a rounded card/slab
    static func drawTopSheen(in rect: NSRect, radius: CGFloat) {
        NSGraphicsContext.saveGraphicsState()
        let clip = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        clip.addClip()
        Palette.ceramicSheen.setFill()
        NSRect(x: rect.minX + radius * 0.35, y: rect.minY, width: max(0, rect.width - radius * 0.7), height: 1.0).fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    /// Carved recessed ceramic well (--well-bg + subtle inset shadow + bottom sheen)
    static func drawRecessedWell(in rect: NSRect, radius: CGFloat, focusRing: NSColor? = nil) {
        let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        Palette.wellBg.setFill()
        path.fill()

        NSGraphicsContext.saveGraphicsState()
        path.addClip()
        // Top inner shadow lip
        let topGrad = NSGradient(colors: [Palette.wellShadow, Palette.wellShadow.withAlphaComponent(0.0)])
        topGrad?.draw(in: NSRect(x: rect.minX, y: rect.minY, width: rect.width, height: 4.0), angle: 90)
        // Subtle bottom lip sheen
        Palette.ceramicSheen.withAlphaComponent(Palette.active.isDark ? 0.04 : 0.55).setFill()
        NSRect(x: rect.minX + 4, y: rect.maxY - 1.0, width: max(0, rect.width - 8), height: 1.0).fill()
        NSGraphicsContext.restoreGraphicsState()

        if let ring = focusRing {
            ring.withAlphaComponent(0.65).setStroke()
            let strokePath = NSBezierPath(roundedRect: rect.insetBy(dx: 0.75, dy: 0.75), xRadius: max(1, radius - 0.75), yRadius: max(1, radius - 0.75))
            strokePath.lineWidth = 1.25
            strokePath.stroke()
        }
    }
}

// MARK: - Domain Model (Shared Backing File Contract)

enum Stem: String, CaseIterable, Equatable {
    case error   = "┆"
    case blocked = "┃"
    case working = "╵"
    case done    = "•"
    case idle    = "◦"

    static let cycleOrder: [Stem] = [.idle, .working, .blocked, .error, .done]

    var color: NSColor {
        switch self {
        case .error:   return Palette.stemError
        case .blocked: return Palette.stemBlocked
        case .working: return Palette.stemWorking
        case .done:    return Palette.stemDone
        case .idle:    return Palette.stemIdle
        }
    }

    var next: Stem {
        guard let idx = Self.cycleOrder.firstIndex(of: self) else { return .idle }
        return Self.cycleOrder[(idx + 1) % Self.cycleOrder.count]
    }

    static func parseLeading(_ str: Substring) -> (Stem, Substring)? {
        guard let first = str.first, let stem = Stem(rawValue: String(first)) else {
            return nil
        }
        let afterStem = str.dropFirst()
        if afterStem.isEmpty {
            return (stem, afterStem)
        }
        if afterStem.first == " " {
            return (stem, afterStem.dropFirst())
        }
        return nil
    }
}

enum TriageTag: String, CaseIterable, Equatable {
    case team = "→team"
    case keep = "→keep"
    case drop = "→drop"

    var color: NSColor {
        switch self {
        case .team: return Palette.stemWorking
        case .keep: return Palette.stemDone
        case .drop: return Palette.stemError
        }
    }

    var pillBackground: NSColor {
        switch self {
        case .team: return Palette.active.infoWash
        case .keep: return Palette.active.successWash
        case .drop: return Palette.active.dangerWash
        }
    }
}

struct BulletItem: Equatable {
    var id: UUID = UUID()
    var indent: Int // 0 = "- ", 1 = "  - ", etc.
    var stem: Stem?
    var text: String

    func foldKey(columnTitle: String) -> String {
        "\(columnTitle.lowercased())|\(indent)|\(text)"
    }
}

enum ThreadEntry: Equatable {
    case item(BulletItem)
    case raw(String)

    var item: BulletItem? {
        if case .item(let b) = self { return b }
        return nil
    }
}

struct ThreadColumn: Equatable {
    var id: UUID = UUID()
    var stem: Stem
    var title: String
    var triage: TriageTag?
    var entries: [ThreadEntry]

    var isInbox: Bool {
        title.trimmingCharacters(in: .whitespaces).lowercased() == "inbox"
    }

    func subtreeRange(at entryIndex: Int) -> Range<Int> {
        guard entryIndex >= 0, entryIndex < entries.count,
              case .item(let root) = entries[entryIndex] else {
            return entryIndex..<min(entryIndex + 1, entries.count)
        }
        var end = entryIndex + 1
        while end < entries.count {
            switch entries[end] {
            case .item(let child):
                if child.indent > root.indent {
                    end += 1
                } else {
                    return entryIndex..<end
                }
            case .raw:
                // Include raw lines only if followed by a deeper item in this subtree
                var lookahead = end + 1
                while lookahead < entries.count, case .raw = entries[lookahead] {
                    lookahead += 1
                }
                if lookahead < entries.count, case .item(let nextItem) = entries[lookahead], nextItem.indent > root.indent {
                    end = lookahead + 1
                } else {
                    return entryIndex..<end
                }
            }
        }
        return entryIndex..<end
    }

    func descendantCount(at entryIndex: Int) -> Int {
        let range = subtreeRange(at: entryIndex)
        var count = 0
        if range.upperBound > entryIndex + 1 {
            for idx in (entryIndex + 1)..<range.upperBound {
                if case .item = entries[idx] { count += 1 }
            }
        }
        return count
    }

    func parentEntryIndex(of entryIndex: Int) -> Int? {
        guard entryIndex > 0, entryIndex < entries.count,
              case .item(let item) = entries[entryIndex], item.indent > 0 else {
            return nil
        }
        var idx = entryIndex - 1
        while idx >= 0 {
            if case .item(let candidate) = entries[idx], candidate.indent < item.indent {
                return idx
            }
            idx -= 1
        }
        return nil
    }

    func serializeHeader() -> String {
        var line = "## \(stem.rawValue) \(title)"
        if let tag = triage {
            line += " \(tag.rawValue)"
        }
        return line
    }

    func serializeEntry(_ entry: ThreadEntry, indentOffset: Int = 0) -> [String] {
        switch entry {
        case .raw(let rawLine):
            return [rawLine]
        case .item(let bullet):
            let effIndent = max(0, bullet.indent - indentOffset)
            let prefix = String(repeating: "  ", count: effIndent) + "- "
            let stemPart = bullet.stem.map { "\($0.rawValue) " } ?? ""
            let parts = bullet.text.components(separatedBy: "\n")
            if parts.count <= 1 {
                return ["\(prefix)\(stemPart)\(bullet.text)"]
            }
            var lines: [String] = ["\(prefix)\(stemPart)\(parts[0])"]
            let contPrefix = String(repeating: "  ", count: effIndent + 1)
            for p in parts.dropFirst() {
                lines.append("\(contPrefix)\(p)")
            }
            return lines
        }
    }

    func serializeMarkdown() -> String {
        var lines: [String] = [serializeHeader()]
        for entry in entries {
            lines.append(contentsOf: serializeEntry(entry))
        }
        return lines.joined(separator: "\n")
    }

    func serializeSubtreeMarkdown(at entryIndex: Int) -> String {
        guard entryIndex >= 0, entryIndex < entries.count,
              case .item(let root) = entries[entryIndex] else {
            return ""
        }
        let range = subtreeRange(at: entryIndex)
        var lines: [String] = []
        for idx in range {
            lines.append(contentsOf: serializeEntry(entries[idx], indentOffset: root.indent))
        }
        return lines.joined(separator: "\n")
    }
}

struct ThunkDocument: Equatable {
    var weekId: String
    var preambleLines: [String]
    var columns: [ThreadColumn]
    var trailingNewline: Bool

    static func empty(weekId: String) -> ThunkDocument {
        ThunkDocument(
            weekId: weekId,
            preambleLines: ["# \(weekId)", ""],
            columns: [ThreadColumn(stem: .idle, title: "Inbox", triage: nil, entries: [])],
            trailingNewline: true
        )
    }

    static func parse(_ content: String, weekId: String) -> ThunkDocument {
        if content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .empty(weekId: weekId)
        }

        let hasTrailingNewline = content.hasSuffix("\n")
        var rawLines = content.components(separatedBy: "\n")
        if hasTrailingNewline && rawLines.last == "" {
            rawLines.removeLast()
        }

        var preamble: [String] = []
        var columns: [ThreadColumn] = []
        var currentCol: ThreadColumn? = nil

        func finishCurrentColumn() {
            guard var col = currentCol else { return }
            // Strip a single canonical blank separator line immediately before the next heading
            if let last = col.entries.last, case .raw(let s) = last, s.isEmpty {
                col.entries.removeLast()
            }
            columns.append(col)
            currentCol = nil
        }

        for line in rawLines {
            if line.hasPrefix("## ") {
                finishCurrentColumn()
                let rest = line.dropFirst(3)
                var stem: Stem = .idle
                var titleSub = rest
                if let parsed = Stem.parseLeading(rest) {
                    stem = parsed.0
                    titleSub = parsed.1
                }
                var titleStr = String(titleSub)
                var triage: TriageTag? = nil
                for tag in TriageTag.allCases {
                    let suffix = " \(tag.rawValue)"
                    if titleStr.hasSuffix(suffix) {
                        triage = tag
                        titleStr = String(titleStr.dropLast(suffix.count))
                        break
                    }
                }
                currentCol = ThreadColumn(stem: stem, title: titleStr, triage: triage, entries: [])
                continue
            }

            if currentCol == nil {
                preamble.append(line)
                continue
            }

            // Parse bullet or continuation or raw line
            if let parsedBullet = Self.parseBulletLine(line) {
                currentCol?.entries.append(.item(parsedBullet))
            } else if !line.isEmpty,
                      let lastIdx = currentCol?.entries.indices.last,
                      case .item(var prevBullet) = currentCol?.entries[lastIdx],
                      let contText = Self.parseContinuationLine(line, bulletIndent: prevBullet.indent) {
                prevBullet.text += "\n" + contText
                currentCol?.entries[lastIdx] = .item(prevBullet)
            } else {
                currentCol?.entries.append(.raw(line))
            }
        }

        if let col = currentCol {
            columns.append(col)
        }

        if preamble.isEmpty {
            preamble = ["# \(weekId)", ""]
        }

        // Ensure ## ◦ inbox is always column 0
        if let inboxIdx = columns.firstIndex(where: { $0.isInbox }) {
            if inboxIdx != 0 {
                let inbox = columns.remove(at: inboxIdx)
                columns.insert(inbox, at: 0)
            }
        } else {
            columns.insert(ThreadColumn(stem: .idle, title: "Inbox", triage: nil, entries: []), at: 0)
        }

        return ThunkDocument(
            weekId: weekId,
            preambleLines: preamble,
            columns: columns,
            trailingNewline: hasTrailingNewline
        )
    }

    private static func parseBulletLine(_ line: String) -> BulletItem? {
        var spaceCount = 0
        var idx = line.startIndex
        while idx < line.endIndex && line[idx] == " " {
            spaceCount += 1
            idx = line.index(after: idx)
        }
        let remainder = line[idx...]
        guard remainder.hasPrefix("- ") else { return nil }
        let afterDash = remainder.dropFirst(2)
        let indent = spaceCount / 2
        if let parsed = Stem.parseLeading(afterDash) {
            return BulletItem(indent: indent, stem: parsed.0, text: String(parsed.1))
        }
        return BulletItem(indent: indent, stem: nil, text: String(afterDash))
    }

    private static func parseContinuationLine(_ line: String, bulletIndent: Int) -> String? {
        let requiredSpaces = (bulletIndent + 1) * 2
        let prefix = String(repeating: " ", count: requiredSpaces)
        guard line.hasPrefix(prefix) else { return nil }
        let rest = line.dropFirst(requiredSpaces)
        guard !rest.isEmpty, !rest.hasPrefix("- "), !rest.hasPrefix("#") else { return nil }
        return String(rest)
    }

    func serialize() -> String {
        var lines: [String] = preambleLines
        for (idx, col) in columns.enumerated() {
            if idx > 0 {
                lines.append("")
            }
            lines.append(col.serializeHeader())
            for entry in col.entries {
                lines.append(contentsOf: col.serializeEntry(entry))
            }
        }
        var out = lines.joined(separator: "\n")
        if trailingNewline {
            out += "\n"
        }
        return out
    }
}

// MARK: - ISO 8601 Week Helpers

enum WeekHelper {
    private static var isoCalendar: Calendar {
        var cal = Calendar(identifier: .iso8601)
        cal.timeZone = TimeZone.current
        return cal
    }

    static func weekId(for date: Date = Date()) -> String {
        let cal = isoCalendar
        let year = cal.component(.yearForWeekOfYear, from: date)
        let week = cal.component(.weekOfYear, from: date)
        return String(format: "%04d-W%02d", year, week)
    }

    static func adjacentWeekId(from weekId: String, deltaWeeks: Int) -> String? {
        let parts = weekId.uppercased().components(separatedBy: "-W")
        guard parts.count == 2, let year = Int(parts[0]), let week = Int(parts[1]) else {
            return nil
        }
        let cal = isoCalendar
        var comps = DateComponents()
        comps.yearForWeekOfYear = year
        comps.weekOfYear = week
        comps.weekday = 2 // Monday
        guard let baseDate = cal.date(from: comps),
              let targetDate = cal.date(byAdding: .weekOfYear, value: deltaWeeks, to: baseDate) else {
            return nil
        }
        return self.weekId(for: targetDate)
    }

    static func isValidWeekId(_ str: String) -> Bool {
        let upper = str.uppercased()
        let parts = upper.components(separatedBy: "-W")
        guard parts.count == 2, parts[0].count == 4, parts[1].count == 2,
              let _ = Int(parts[0]), let w = Int(parts[1]), (1...53).contains(w) else {
            return false
        }
        return true
    }

    static func currentTimestamp() -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "HH:mm"
        return fmt.string(from: Date())
    }
}

// MARK: - Fold Persistence & File Store

func thunkHomeDirectory() -> URL {
    if let envHome = ProcessInfo.processInfo.environment["HOME"], !envHome.isEmpty {
        return URL(fileURLWithPath: envHome, isDirectory: true)
    }
    return FileManager.default.homeDirectoryForCurrentUser
}

final class FoldStore {
    private struct PersistedState: Codable {
        var phase: String?
        var folds: [String: [String]]
    }

    private let stateURL: URL
    private var cache: [String: Set<String>] = [:]
    private(set) var phase: Phase = .dusk

    init() {
        let home = thunkHomeDirectory()
        self.stateURL = home.appendingPathComponent(".local/state/thunk.json")
        load()
    }

    func foldedKeys(for weekId: String) -> Set<String> {
        cache[weekId] ?? []
    }

    func setFoldedKeys(_ keys: Set<String>, for weekId: String) {
        cache[weekId] = keys
        save()
    }

    func setPhase(_ newPhase: Phase) {
        phase = newPhase
        save()
    }

    func load() {
        guard let data = try? Data(contentsOf: stateURL) else { return }
        if let wrapped = try? JSONDecoder().decode(PersistedState.self, from: data) {
            if let p = wrapped.phase, let parsed = Phase.parse(p) {
                phase = parsed
            }
            for (k, v) in wrapped.folds {
                cache[k] = Set(v)
            }
            return
        }
        // Backward compatibility with flat { weekId: [keys] } format
        if let dict = try? JSONDecoder().decode([String: [String]].self, from: data) {
            for (k, v) in dict {
                cache[k] = Set(v)
            }
        }
    }

    private func save() {
        let dir = stateURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let payload = PersistedState(
            phase: phase.rawValue,
            folds: cache.mapValues { Array($0).sorted() }
        )
        guard let data = try? JSONEncoder().encode(payload) else { return }
        let tmp = dir.appendingPathComponent(".thunk-state-\(UUID().uuidString).tmp")
        do {
            try data.write(to: tmp, options: [])
            _ = rename(tmp.path, stateURL.path)
        } catch {
            try? FileManager.default.removeItem(at: tmp)
        }
    }
}

final class ScratchFileStore {
    let directoryURL: URL
    private(set) var currentWeekId: String
    private var lastDiskContent: String = ""
    private var saveWorkItem: DispatchWorkItem?
    private var watchSource: DispatchSourceFileSystemObject?
    private var watchFD: Int32 = -1
    private var reloadDebounceWorkItem: DispatchWorkItem?

    var onExternalChange: ((ThunkDocument) -> Void)?

    init(weekId: String = WeekHelper.weekId()) {
        let home = thunkHomeDirectory()
        self.directoryURL = home.appendingPathComponent("notes/scratch")
        self.currentWeekId = weekId
        try? FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
    }

    deinit {
        stopWatching()
    }

    func fileURL(for weekId: String? = nil) -> URL {
        let w = weekId ?? currentWeekId
        return directoryURL.appendingPathComponent("\(w).md")
    }

    func listAvailableWeeks() -> [String] {
        guard let items = try? FileManager.default.contentsOfDirectory(atPath: directoryURL.path) else {
            return [currentWeekId]
        }
        var weeks: [String] = items.compactMap { name in
            guard name.hasSuffix(".md") else { return nil }
            let base = String(name.dropLast(3))
            return WeekHelper.isValidWeekId(base) ? base : nil
        }
        if !weeks.contains(currentWeekId) {
            weeks.append(currentWeekId)
        }
        return weeks.sorted(by: >)
    }

    func switchWeek(to weekId: String) -> ThunkDocument {
        flushPendingSave()
        currentWeekId = weekId.uppercased()
        return loadCurrent()
    }

    func loadWeek(_ weekId: String) -> ThunkDocument? {
        let url = fileURL(for: weekId)
        guard let content = try? String(contentsOf: url, encoding: .utf8) else {
            return nil
        }
        return ThunkDocument.parse(content, weekId: weekId)
    }

    func loadCurrent() -> ThunkDocument {
        let url = fileURL()
        if let content = try? String(contentsOf: url, encoding: .utf8) {
            lastDiskContent = content
            return ThunkDocument.parse(content, weekId: currentWeekId)
        }
        let fresh = ThunkDocument.empty(weekId: currentWeekId)
        lastDiskContent = fresh.serialize()
        return fresh
    }

    func checkExternalChange() -> ThunkDocument? {
        let url = fileURL()
        guard let content = try? String(contentsOf: url, encoding: .utf8) else {
            return nil
        }
        if content != lastDiskContent {
            lastDiskContent = content
            return ThunkDocument.parse(content, weekId: currentWeekId)
        }
        return nil
    }

    func scheduleSave(_ document: ThunkDocument) {
        saveWorkItem?.cancel()
        let content = document.serialize()
        let url = fileURL(for: document.weekId)
        let work = DispatchWorkItem { [weak self] in
            self?.atomicWrite(content: content, to: url)
        }
        saveWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: work)
    }

    func flushPendingSave(document: ThunkDocument? = nil) {
        if let doc = document {
            saveWorkItem?.cancel()
            saveWorkItem = nil
            atomicWrite(content: doc.serialize(), to: fileURL(for: doc.weekId))
        } else if let work = saveWorkItem {
            work.perform()
            work.cancel()
            saveWorkItem = nil
        }
    }

    private func atomicWrite(content: String, to url: URL) {
        let dir = url.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let tmp = dir.appendingPathComponent(".thunk-tmp-\(UUID().uuidString)")
        do {
            guard let data = content.data(using: .utf8) else { return }
            try data.write(to: tmp, options: [])
            if rename(tmp.path, url.path) == 0 {
                lastDiskContent = content
            } else {
                try? FileManager.default.removeItem(at: tmp)
            }
        } catch {
            try? FileManager.default.removeItem(at: tmp)
        }
    }

    func startWatching() {
        stopWatching()
        try? FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        let fd = open(directoryURL.path, O_EVTONLY)
        guard fd >= 0 else { return }
        watchFD = fd
        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .rename, .extend, .attrib],
            queue: .main
        )
        source.setEventHandler { [weak self] in
            self?.handleDirectoryEvent()
        }
        source.setCancelHandler {
            close(fd)
        }
        watchSource = source
        source.resume()
    }

    func stopWatching() {
        watchSource?.cancel()
        watchSource = nil
        watchFD = -1
    }

    private func handleDirectoryEvent() {
        reloadDebounceWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            if let updated = self.checkExternalChange() {
                self.onExternalChange?(updated)
            }
        }
        reloadDebounceWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: work)
    }
}

// MARK: - Core State & Outliner Engine

struct Selection: Equatable {
    var colIndex: Int
    var entryIndex: Int? // nil = column header, non-nil = entry index in column.entries
}

enum ThunkMode: Equatable {
    case nav
    case edit(isNew: Bool)
    case filter
    case command
}

struct VisibleRow: Equatable {
    let colIndex: Int
    let entryIndex: Int? // nil = header
    let item: BulletItem?
    let isFolded: Bool
    let hiddenDescendantCount: Int
    let hasChildren: Bool
}

struct UndoSnapshot {
    let document: ThunkDocument
    let selection: Selection
}

final class ThunkEngine {
    var document: ThunkDocument
    var selection: Selection
    var mode: ThunkMode = .nav
    var isZoomed: Bool = false
    var filterQuery: String = ""
    var foldedKeys: Set<String> = []
    var pendingDeleteKey: Bool = false
    var statusMessage: String? = nil

    private var undoStack: [UndoSnapshot] = []
    private var redoStack: [UndoSnapshot] = []

    init(document: ThunkDocument, foldedKeys: Set<String> = []) {
        self.document = document
        self.foldedKeys = foldedKeys
        let firstItem = document.columns.first?.entries.firstIndex(where: { $0.item != nil })
        self.selection = Selection(colIndex: 0, entryIndex: firstItem)
    }

    // MARK: Snapshots / Undo

    func pushUndo() {
        undoStack.append(UndoSnapshot(document: document, selection: selection))
        if undoStack.count > 100 {
            undoStack.removeFirst()
        }
        redoStack.removeAll()
    }

    @discardableResult
    func undo() -> Bool {
        guard let snap = undoStack.popLast() else { return false }
        redoStack.append(UndoSnapshot(document: document, selection: selection))
        document = snap.document
        selection = snap.selection
        clampSelection()
        return true
    }

    @discardableResult
    func redo() -> Bool {
        guard let snap = redoStack.popLast() else { return false }
        undoStack.append(UndoSnapshot(document: document, selection: selection))
        document = snap.document
        selection = snap.selection
        clampSelection()
        return true
    }

    // MARK: Visible Rows & Filtering

    func visibleColumnIndices() -> [Int] {
        let q = filterQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty {
            return Array(document.columns.indices)
        }
        return document.columns.indices.filter { colIdx in
            columnMatchesFilter(colIdx, query: q)
        }
    }

    private func columnMatchesFilter(_ colIdx: Int, query q: String) -> Bool {
        let col = document.columns[colIdx]
        if col.title.lowercased().contains(q) { return true }
        if let tag = col.triage, tag.rawValue.lowercased().contains(q) { return true }
        for entry in col.entries {
            if case .item(let b) = entry, b.text.lowercased().contains(q) {
                return true
            }
        }
        return false
    }

    func visibleRows(for colIndex: Int) -> [VisibleRow] {
        guard colIndex >= 0, colIndex < document.columns.count else { return [] }
        let col = document.columns[colIndex]
        let q = filterQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let filtering = !q.isEmpty

        let headerMatches = filtering && (
            col.title.lowercased().contains(q) ||
            (col.triage?.rawValue.lowercased().contains(q) ?? false)
        )

        var matchedEntryIndices = Set<Int>()
        if filtering && !headerMatches {
            for (idx, entry) in col.entries.enumerated() {
                if case .item(let b) = entry, b.text.lowercased().contains(q) {
                    matchedEntryIndices.insert(idx)
                    // Include ancestor chain for context
                    var cursor = idx
                    while let parent = col.parentEntryIndex(of: cursor) {
                        matchedEntryIndices.insert(parent)
                        cursor = parent
                    }
                }
            }
        }

        var rows: [VisibleRow] = [
            VisibleRow(colIndex: colIndex, entryIndex: nil, item: nil, isFolded: false, hiddenDescendantCount: 0, hasChildren: false)
        ]

        var skipUntil = -1
        for idx in col.entries.indices {
            if idx < skipUntil { continue }
            guard case .item(let bullet) = col.entries[idx] else { continue }

            if filtering && !headerMatches && !matchedEntryIndices.contains(idx) {
                continue
            }

            let descCount = col.descendantCount(at: idx)
            let key = bullet.foldKey(columnTitle: col.title)
            let isFolded = !filtering && descCount > 0 && foldedKeys.contains(key)

            rows.append(VisibleRow(
                colIndex: colIndex,
                entryIndex: idx,
                item: bullet,
                isFolded: isFolded,
                hiddenDescendantCount: isFolded ? descCount : 0,
                hasChildren: descCount > 0
            ))

            if isFolded {
                skipUntil = col.subtreeRange(at: idx).upperBound
            }
        }
        return rows
    }

    func clampSelection() {
        let visCols = visibleColumnIndices()
        guard !visCols.isEmpty else {
            selection = Selection(colIndex: 0, entryIndex: nil)
            return
        }
        if !visCols.contains(selection.colIndex) {
            selection.colIndex = visCols[0]
            selection.entryIndex = nil
        }
        let rows = visibleRows(for: selection.colIndex)
        if let eIdx = selection.entryIndex {
            if !rows.contains(where: { $0.entryIndex == eIdx }) {
                selection.entryIndex = rows.last(where: { $0.entryIndex != nil })?.entryIndex
            }
        }
    }

    // MARK: Navigation

    func moveColumn(delta: Int) {
        let visCols = visibleColumnIndices()
        guard !visCols.isEmpty else { return }
        let curPos = visCols.firstIndex(of: selection.colIndex) ?? 0
        let targetPos = max(0, min(visCols.count - 1, curPos + delta))
        guard targetPos != curPos else { return }

        let oldRows = visibleRows(for: selection.colIndex)
        let oldRowPos = oldRows.firstIndex(where: { $0.entryIndex == selection.entryIndex }) ?? 0

        let newColIdx = visCols[targetPos]
        let newRows = visibleRows(for: newColIdx)
        let targetRowPos = min(oldRowPos, max(0, newRows.count - 1))
        selection = Selection(colIndex: newColIdx, entryIndex: newRows[targetRowPos].entryIndex)
    }

    func moveRow(delta: Int) {
        let rows = visibleRows(for: selection.colIndex)
        guard !rows.isEmpty else { return }
        let curPos = rows.firstIndex(where: { $0.entryIndex == selection.entryIndex }) ?? 0
        let targetPos = max(0, min(rows.count - 1, curPos + delta))
        selection.entryIndex = rows[targetPos].entryIndex
    }

    // MARK: Fold

    @discardableResult
    func toggleFold(at target: Selection? = nil) -> Bool {
        let sel = target ?? selection
        guard sel.colIndex >= 0, sel.colIndex < document.columns.count else { return false }
        let col = document.columns[sel.colIndex]

        if let eIdx = sel.entryIndex, eIdx < col.entries.count, case .item(let bullet) = col.entries[eIdx] {
            guard col.descendantCount(at: eIdx) > 0 else { return false }
            let key = bullet.foldKey(columnTitle: col.title)
            if foldedKeys.contains(key) {
                foldedKeys.remove(key)
            } else {
                foldedKeys.insert(key)
            }
            return true
        } else {
            // On column header: fold or unfold all top-level parents in column
            var parentKeys: [String] = []
            for idx in col.entries.indices {
                if case .item(let b) = col.entries[idx], b.indent == 0, col.descendantCount(at: idx) > 0 {
                    parentKeys.append(b.foldKey(columnTitle: col.title))
                }
            }
            guard !parentKeys.isEmpty else { return false }
            let anyUnfolded = parentKeys.contains { !foldedKeys.contains($0) }
            if anyUnfolded {
                parentKeys.forEach { foldedKeys.insert($0) }
            } else {
                parentKeys.forEach { foldedKeys.remove($0) }
            }
            return true
        }
    }

    // MARK: Structural Mutations

    @discardableResult
    func moveSubtreeVertical(delta: Int) -> Bool {
        guard let eIdx = selection.entryIndex,
              selection.colIndex < document.columns.count else { return false }
        let col = document.columns[selection.colIndex]
        guard eIdx < col.entries.count, case .item(let root) = col.entries[eIdx] else { return false }

        let range = col.subtreeRange(at: eIdx)

        if delta < 0 {
            // Find previous sibling at same indent (stop at parent boundary)
            var search = range.lowerBound - 1
            var prevSiblingStart: Int? = nil
            while search >= 0 {
                if case .item(let cand) = col.entries[search] {
                    if cand.indent < root.indent { break }
                    if cand.indent == root.indent {
                        prevSiblingStart = search
                        break
                    }
                }
                search -= 1
            }
            guard let prevStart = prevSiblingStart else { return false }
            pushUndo()
            var entries = document.columns[selection.colIndex].entries
            let moving = Array(entries[range])
            entries.removeSubrange(range)
            entries.insert(contentsOf: moving, at: prevStart)
            document.columns[selection.colIndex].entries = entries
            selection.entryIndex = prevStart
            return true
        } else if delta > 0 {
            // Find next sibling at same indent right after subtree
            var search = range.upperBound
            while search < col.entries.count, case .raw = col.entries[search] {
                search += 1
            }
            guard search < col.entries.count,
                  case .item(let nextItem) = col.entries[search],
                  nextItem.indent == root.indent else {
                return false
            }
            let nextRange = col.subtreeRange(at: search)
            pushUndo()
            var entries = document.columns[selection.colIndex].entries
            let moving = Array(entries[range])
            let afterCount = nextRange.upperBound - range.upperBound
            entries.removeSubrange(range)
            let insertAt = range.lowerBound + afterCount
            entries.insert(contentsOf: moving, at: insertAt)
            document.columns[selection.colIndex].entries = entries
            selection.entryIndex = insertAt
            return true
        }
        return false
    }

    @discardableResult
    func moveSubtreeHorizontal(delta: Int) -> Bool {
        let visCols = visibleColumnIndices()
        guard let curPos = visCols.firstIndex(of: selection.colIndex) else { return false }
        let targetPos = curPos + delta
        guard targetPos >= 0, targetPos < visCols.count else { return false }
        let targetColIdx = visCols[targetPos]

        // If on column header: reorder non-inbox column
        if selection.entryIndex == nil {
            guard selection.colIndex > 0, targetColIdx > 0 else { return false }
            pushUndo()
            document.columns.swapAt(selection.colIndex, targetColIdx)
            selection.colIndex = targetColIdx
            return true
        }

        // Spatial move of entire subtree to target column
        guard let eIdx = selection.entryIndex else { return false }
        let col = document.columns[selection.colIndex]
        guard eIdx < col.entries.count, case .item(let root) = col.entries[eIdx] else { return false }
        let range = col.subtreeRange(at: eIdx)

        pushUndo()
        var slice = Array(document.columns[selection.colIndex].entries[range])
        // Normalize indent so moved subtree root lands at indent 0
        for i in slice.indices {
            if case .item(var b) = slice[i] {
                b.indent = max(0, b.indent - root.indent)
                slice[i] = .item(b)
            }
        }
        document.columns[selection.colIndex].entries.removeSubrange(range)
        let newIndex = document.columns[targetColIdx].entries.count
        document.columns[targetColIdx].entries.append(contentsOf: slice)
        selection = Selection(colIndex: targetColIdx, entryIndex: newIndex)
        return true
    }

    @discardableResult
    func demoteSubtree() -> Bool {
        guard let eIdx = selection.entryIndex,
              selection.colIndex < document.columns.count else { return false }
        let col = document.columns[selection.colIndex]
        guard eIdx < col.entries.count, case .item(let root) = col.entries[eIdx] else { return false }

        // Require a preceding item with indent >= root.indent so indent increases by at most +1 over parent
        var prevItemIndent: Int? = nil
        var search = eIdx - 1
        while search >= 0 {
            if case .item(let prev) = col.entries[search] {
                prevItemIndent = prev.indent
                break
            }
            search -= 1
        }
        guard let prevIndent = prevItemIndent, root.indent <= prevIndent else { return false }

        let range = col.subtreeRange(at: eIdx)
        pushUndo()
        for idx in range {
            if case .item(var b) = document.columns[selection.colIndex].entries[idx] {
                b.indent += 1
                document.columns[selection.colIndex].entries[idx] = .item(b)
            }
        }
        // Unfold new parent if it was folded so the demoted item stays visible
        if let parentIdx = document.columns[selection.colIndex].parentEntryIndex(of: eIdx),
           case .item(let parentItem) = document.columns[selection.colIndex].entries[parentIdx] {
            foldedKeys.remove(parentItem.foldKey(columnTitle: col.title))
        }
        return true
    }

    @discardableResult
    func promoteSubtree() -> Bool {
        guard let eIdx = selection.entryIndex,
              selection.colIndex < document.columns.count else { return false }
        let col = document.columns[selection.colIndex]
        guard eIdx < col.entries.count, case .item(let root) = col.entries[eIdx],
              root.indent > 0 else { return false }

        let range = col.subtreeRange(at: eIdx)
        pushUndo()
        for idx in range {
            if case .item(var b) = document.columns[selection.colIndex].entries[idx] {
                b.indent = max(0, b.indent - 1)
                document.columns[selection.colIndex].entries[idx] = .item(b)
            }
        }
        return true
    }

    @discardableResult
    func insertSibling(below: Bool, initialText: String = "", pushSnapshot: Bool = true) -> Selection {
        if pushSnapshot { pushUndo() }
        let colIdx = selection.colIndex
        let col = document.columns[colIdx]

        if let eIdx = selection.entryIndex, eIdx < col.entries.count, case .item(let item) = col.entries[eIdx] {
            let insertAt = below ? col.subtreeRange(at: eIdx).upperBound : eIdx
            let newBullet = BulletItem(indent: item.indent, stem: nil, text: initialText)
            document.columns[colIdx].entries.insert(.item(newBullet), at: insertAt)
            selection = Selection(colIndex: colIdx, entryIndex: insertAt)
        } else {
            let newBullet = BulletItem(indent: 0, stem: nil, text: initialText)
            document.columns[colIdx].entries.insert(.item(newBullet), at: 0)
            selection = Selection(colIndex: colIdx, entryIndex: 0)
        }
        return selection
    }

    @discardableResult
    func insertInboxCapture() -> Selection {
        pushUndo()
        filterQuery = ""
        let timestamp = "\(WeekHelper.currentTimestamp()) "
        let newBullet = BulletItem(indent: 0, stem: nil, text: timestamp)
        let idx = document.columns[0].entries.count
        document.columns[0].entries.append(.item(newBullet))
        selection = Selection(colIndex: 0, entryIndex: idx)
        return selection
    }

    @discardableResult
    func createNewThread() -> Selection {
        pushUndo()
        filterQuery = ""
        let newCol = ThreadColumn(stem: .idle, title: "", triage: nil, entries: [])
        document.columns.append(newCol)
        selection = Selection(colIndex: document.columns.count - 1, entryIndex: nil)
        return selection
    }

    @discardableResult
    func cycleStem(clearItemStem: Bool = false) -> Bool {
        guard selection.colIndex < document.columns.count else { return false }
        pushUndo()
        if let eIdx = selection.entryIndex,
           eIdx < document.columns[selection.colIndex].entries.count,
           case .item(var bullet) = document.columns[selection.colIndex].entries[eIdx] {
            if clearItemStem {
                bullet.stem = nil
            } else if let current = bullet.stem {
                bullet.stem = current == .done ? nil : current.next
            } else {
                bullet.stem = .idle
            }
            document.columns[selection.colIndex].entries[eIdx] = .item(bullet)
            return true
        } else {
            document.columns[selection.colIndex].stem = document.columns[selection.colIndex].stem.next
            return true
        }
    }

    @discardableResult
    func toggleTriage(_ tag: TriageTag) -> Bool {
        guard selection.colIndex < document.columns.count else { return false }
        pushUndo()
        if document.columns[selection.colIndex].triage == tag {
            document.columns[selection.colIndex].triage = nil
        } else {
            document.columns[selection.colIndex].triage = tag
        }
        return true
    }

    @discardableResult
    func deleteFocused() -> Bool {
        guard selection.colIndex < document.columns.count else { return false }

        if let eIdx = selection.entryIndex {
            let col = document.columns[selection.colIndex]
            guard eIdx < col.entries.count, case .item(let bullet) = col.entries[eIdx] else { return false }
            let range = col.subtreeRange(at: eIdx)
            let deletedTitle = bullet.text.isEmpty ? "item" : bullet.text
            pushUndo()
            document.columns[selection.colIndex].entries.removeSubrange(range)
            let shortTitle = deletedTitle.count > 24 ? String(deletedTitle.prefix(24)) + "…" : deletedTitle
            statusMessage = "Deleted '\(shortTitle)' — u / ⌘Z to undo"
            // Select nearest visible item
            let rows = visibleRows(for: selection.colIndex)
            if let nextItem = rows.first(where: { ($0.entryIndex ?? -1) >= eIdx })?.entryIndex {
                selection.entryIndex = nextItem
            } else if let prevItem = rows.last(where: { $0.entryIndex != nil })?.entryIndex {
                selection.entryIndex = prevItem
            } else {
                selection.entryIndex = nil
            }
            return true
        } else {
            // Deleting a column header
            if document.columns[selection.colIndex].isInbox || selection.colIndex == 0 {
                statusMessage = "Inbox cannot be deleted"
                return false
            }
            let deletedTitle = document.columns[selection.colIndex].title
            pushUndo()
            document.columns.remove(at: selection.colIndex)
            let shortTitle = deletedTitle.count > 24 ? String(deletedTitle.prefix(24)) + "…" : deletedTitle
            statusMessage = "Deleted '\(shortTitle)' — u / ⌘Z to undo"
            selection.colIndex = max(0, min(selection.colIndex, document.columns.count - 1))
            selection.entryIndex = nil
            clampSelection()
            return true
        }
    }

    func focusedMarkdown() -> (text: String, label: String) {
        guard selection.colIndex < document.columns.count else { return ("", "nothing") }
        let col = document.columns[selection.colIndex]
        if let eIdx = selection.entryIndex {
            return (col.serializeSubtreeMarkdown(at: eIdx), "copied subtree")
        }
        return (col.serializeMarkdown(), "copied thread")
    }

    func commitEdit(text: String, isNew: Bool) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard selection.colIndex < document.columns.count else { return false }

        if let eIdx = selection.entryIndex,
           eIdx < document.columns[selection.colIndex].entries.count,
           case .item(var bullet) = document.columns[selection.colIndex].entries[eIdx] {
            if isNew && trimmed.isEmpty {
                document.columns[selection.colIndex].entries.remove(at: eIdx)
                clampSelection()
                return false
            }
            // Strip trailing whitespace on single-line, preserve intentional internal newlines
            let cleaned = text.trimmingCharacters(in: CharacterSet(charactersIn: "\r"))
            if bullet.text != cleaned {
                if !isNew { pushUndo() }
                bullet.text = cleaned
                document.columns[selection.colIndex].entries[eIdx] = .item(bullet)
                return true
            }
            return isNew
        } else {
            // Editing column header title
            if isNew && trimmed.isEmpty {
                if selection.colIndex > 0 {
                    document.columns.remove(at: selection.colIndex)
                    selection.colIndex = max(0, selection.colIndex - 1)
                    selection.entryIndex = nil
                }
                return false
            }
            let cleaned = trimmed.replacingOccurrences(of: "\n", with: " ")
            if !cleaned.isEmpty && document.columns[selection.colIndex].title != cleaned {
                if !isNew { pushUndo() }
                // Prevent renaming inbox to something else accidentally? Allow if non-zero
                if selection.colIndex == 0 && cleaned.lowercased() != "inbox" {
                    statusMessage = "Column 0 stays Inbox"
                    return false
                }
                document.columns[selection.colIndex].title = cleaned
                return true
            }
            return isNew
        }
    }

    func splitPasteIntoBullets(lines: [String], currentPrefix: String, currentSuffix: String) {
        guard let eIdx = selection.entryIndex,
              selection.colIndex < document.columns.count,
              eIdx < document.columns[selection.colIndex].entries.count,
              case .item(var firstBullet) = document.columns[selection.colIndex].entries[eIdx] else {
            return
        }
        let nonEmpty = lines.map { Self.stripBulletPrefix($0) }.filter { !$0.isEmpty }
        guard !nonEmpty.isEmpty else { return }

        pushUndo()
        firstBullet.text = currentPrefix + nonEmpty[0] + (nonEmpty.count == 1 ? currentSuffix : "")
        document.columns[selection.colIndex].entries[eIdx] = .item(firstBullet)

        if nonEmpty.count > 1 {
            var insertAt = eIdx + 1
            for (offset, lineText) in nonEmpty.dropFirst().enumerated() {
                let isLast = (offset == nonEmpty.count - 2)
                let finalText = isLast ? (lineText + currentSuffix) : lineText
                let newBullet = BulletItem(indent: firstBullet.indent, stem: nil, text: finalText)
                document.columns[selection.colIndex].entries.insert(.item(newBullet), at: insertAt)
                insertAt += 1
            }
            selection.entryIndex = insertAt - 1
        }
    }

    private static func stripBulletPrefix(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespaces)
        for prefix in ["- ", "* ", "• "] {
            if s.hasPrefix(prefix) {
                s = String(s.dropFirst(prefix.count))
                break
            }
        }
        return s.trimmingCharacters(in: .whitespaces)
    }

    func carryUnfinished(from prevDoc: ThunkDocument) -> (threads: Int, inboxItems: Int) {
        let existingTitles = Set(document.columns.map { $0.title.lowercased() })
        let existingInboxTexts = Set(document.columns[0].entries.compactMap { $0.item?.text.lowercased() })

        var threadsAdded = 0
        var inboxAdded = 0
        var newCols: [ThreadColumn] = []
        var newInboxEntries: [ThreadEntry] = []

        for col in prevDoc.columns {
            if col.isInbox {
                for entry in col.entries {
                    if case .item(let b) = entry, b.stem != .done, !existingInboxTexts.contains(b.text.lowercased()) {
                        newInboxEntries.append(.item(BulletItem(indent: b.indent, stem: b.stem, text: b.text)))
                        inboxAdded += 1
                    }
                }
            } else {
                guard col.stem != .done, col.triage != .drop else { continue }
                guard !existingTitles.contains(col.title.lowercased()) else { continue }
                let copiedEntries: [ThreadEntry] = col.entries.map { entry in
                    switch entry {
                    case .raw(let r): return .raw(r)
                    case .item(let b): return .item(BulletItem(indent: b.indent, stem: b.stem, text: b.text))
                    }
                }
                newCols.append(ThreadColumn(stem: col.stem, title: col.title, triage: col.triage, entries: copiedEntries))
                threadsAdded += 1
            }
        }

        if threadsAdded > 0 || inboxAdded > 0 {
            pushUndo()
            document.columns[0].entries.append(contentsOf: newInboxEntries)
            document.columns.append(contentsOf: newCols)
        }
        return (threadsAdded, inboxAdded)
    }
}

// MARK: - Single Swapped-In NSTextView Overlay (Dictation / Hex / IME Native)

final class ThunkEditorTextView: NSTextView {
    var onCommitAndNext: ((String) -> Void)?
    var onCommitAndExit: ((String) -> Void)?
    var onIndent: (() -> Void)?
    var onOutdent: (() -> Void)?
    var onMultilinePaste: ((_ lines: [String], _ prefix: String, _ suffix: String) -> Void)?
    var onTextHeightChanged: (() -> Void)?
    var isEditingHeader: Bool = false

    override func keyDown(with event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        switch event.keyCode {
        case 53: // Esc
            onCommitAndExit?(string)
            return
        case 36, 76: // Return / Enter
            if flags.contains(.shift) && !isEditingHeader {
                insertNewlineIgnoringFieldEditor(nil)
                onTextHeightChanged?()
            } else if isEditingHeader {
                onCommitAndExit?(string)
            } else {
                onCommitAndNext?(string)
            }
            return
        case 48: // Tab / Shift-Tab
            if !isEditingHeader {
                if flags.contains(.shift) {
                    onOutdent?()
                } else {
                    onIndent?()
                }
                return
            }
        default:
            break
        }
        super.keyDown(with: event)
    }

    override func didChangeText() {
        super.didChangeText()
        onTextHeightChanged?()
    }

    override func paste(_ sender: Any?) {
        if !isEditingHeader,
           let pasted = NSPasteboard.general.string(forType: .string),
           pasted.contains("\n") {
            let normalized = pasted.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
            let lines = normalized.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            if lines.count > 1 {
                let ns = string as NSString
                let sel = selectedRange()
                let prefix = ns.substring(to: sel.location)
                let suffix = ns.substring(from: sel.location + sel.length)
                onMultilinePaste?(lines, prefix, suffix)
                return
            }
        }
        super.paste(sender)
        onTextHeightChanged?()
    }
}

// MARK: - Inline Filter & Command Input Bar

final class ThunkBarTextField: NSTextField, NSTextFieldDelegate {
    var onChange: ((String) -> Void)?
    var onSubmit: ((String) -> Void)?
    var onEscape: (() -> Void)?
    var onMoveSuggestion: ((Int) -> Void)?
    var onCompleteSuggestion: (() -> Void)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        isBordered = false
        drawsBackground = false
        focusRingType = .none
        font = Typography.monoMedium
        textColor = Palette.content
        delegate = self
    }

    required init?(coder: NSCoder) { fatalError() }

    override func becomeFirstResponder() -> Bool {
        let ok = super.becomeFirstResponder()
        if ok, let editor = currentEditor() as? NSTextView {
            editor.insertionPointColor = Palette.accent
        }
        return ok
    }

    func controlTextDidChange(_ obj: Notification) {
        onChange?(stringValue)
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
            onEscape?()
            return true
        }
        if commandSelector == #selector(NSResponder.insertNewline(_:)) {
            onSubmit?(stringValue)
            return true
        }
        if commandSelector == #selector(NSResponder.moveDown(_:)) {
            onMoveSuggestion?(1)
            return true
        }
        if commandSelector == #selector(NSResponder.moveUp(_:)) {
            onMoveSuggestion?(-1)
            return true
        }
        if commandSelector == #selector(NSResponder.insertTab(_:)) {
            onCompleteSuggestion?()
            return true
        }
        return false
    }
}

// MARK: - Custom Flipped Board Canvas View

struct RowHitTarget {
    let rect: NSRect
    let stemRect: NSRect
    let textRect: NSRect
    let colIndex: Int
    let entryIndex: Int?
    let isHeader: Bool
}

struct RailHitTarget {
    let rect: NSRect
    let colIndex: Int
}

final class ThunkBoardView: NSView {
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    weak var controller: ThunkAppController?

    var isPortraitLayout: Bool = false
    private var rowTargets: [RowHitTarget] = []
    private var railTargets: [RailHitTarget] = []
    private var columnRects: [(colIndex: Int, rect: NSRect, isFocused: Bool)] = []
    private var lastViewportSize: NSSize = .zero

    // Layout constants (Studio Mineral ceramic spacing)
    private let outerPad: CGFloat = 18
    private let colGap: CGFloat = 14
    private let defaultColWidth: CGFloat = 348
    private let railWidth: CGFloat = 38
    private let railGap: CGFloat = 8
    private let colPadX: CGFloat = 16
    private let colPadY: CGFloat = 16
    private let headerHeight: CGFloat = 40
    private let rowPadY: CGFloat = 7
    private let indentStep: CGFloat = 18

    func recomputeLayout(viewportSize: NSSize) {
        lastViewportSize = viewportSize
        guard let engine = controller?.engine else { return }

        rowTargets.removeAll()
        railTargets.removeAll()
        columnRects.removeAll()

        let visCols = engine.visibleColumnIndices()
        guard !visCols.isEmpty else {
            frame = NSRect(origin: .zero, size: viewportSize)
            needsDisplay = true
            return
        }

        if engine.isZoomed {
            layoutZoomed(visCols: visCols, viewportSize: viewportSize, engine: engine)
        } else if isPortraitLayout {
            layoutPortraitStack(visCols: visCols, viewportSize: viewportSize, engine: engine)
        } else {
            layoutHorizontalColumns(visCols: visCols, viewportSize: viewportSize, engine: engine)
        }
        needsDisplay = true
    }

    private func layoutHorizontalColumns(visCols: [Int], viewportSize: NSSize, engine: ThunkEngine) {
        let count = CGFloat(visCols.count)
        let availableW = max(320, viewportSize.width - outerPad * 2 - colGap * max(0, count - 1))
        let colW: CGFloat
        if count <= 4 && availableW / count >= defaultColWidth {
            colW = min(440, floor(availableW / count))
        } else {
            colW = defaultColWidth
        }

        var x = outerPad
        var maxBottom: CGFloat = viewportSize.height

        for colIdx in visCols {
            let isFocused = (colIdx == engine.selection.colIndex)
            let colHeight = layoutSingleColumn(colIdx: colIdx, origin: NSPoint(x: x, y: outerPad), width: colW, minHeight: viewportSize.height - outerPad * 2, engine: engine)
            let colRect = NSRect(x: x, y: outerPad, width: colW, height: colHeight)
            columnRects.append((colIdx, colRect, isFocused))
            maxBottom = max(maxBottom, colRect.maxY + outerPad)
            x += colW + colGap
        }

        let totalW = max(viewportSize.width, x - colGap + outerPad)
        frame = NSRect(x: 0, y: 0, width: totalW, height: maxBottom)
    }

    private func layoutPortraitStack(visCols: [Int], viewportSize: NSSize, engine: ThunkEngine) {
        let colW = max(280, viewportSize.width - outerPad * 2)
        var y = outerPad

        for colIdx in visCols {
            let isFocused = (colIdx == engine.selection.colIndex)
            let colHeight = layoutSingleColumn(colIdx: colIdx, origin: NSPoint(x: outerPad, y: y), width: colW, minHeight: 90, engine: engine)
            let colRect = NSRect(x: outerPad, y: y, width: colW, height: colHeight)
            columnRects.append((colIdx, colRect, isFocused))
            y += colHeight + colGap
        }

        let totalH = max(viewportSize.height, y - colGap + outerPad)
        frame = NSRect(x: 0, y: 0, width: viewportSize.width, height: totalH)
    }

    private func layoutZoomed(visCols: [Int], viewportSize: NSSize, engine: ThunkEngine) {
        let focusedCol = engine.selection.colIndex
        let siblings = visCols.filter { $0 != focusedCol }

        if isPortraitLayout {
            // Portrait zoomed: slim horizontal sibling strips at top, focused column fills rest
            let fullW = max(280, viewportSize.width - outerPad * 2)
            var y = outerPad
            for sibIdx in siblings {
                let rect = NSRect(x: outerPad, y: y, width: fullW, height: 28)
                railTargets.append(RailHitTarget(rect: rect, colIndex: sibIdx))
                y += 28 + railGap
            }
            let remainingH = max(240, viewportSize.height - y - outerPad)
            let colH = layoutSingleColumn(colIdx: focusedCol, origin: NSPoint(x: outerPad, y: y), width: fullW, minHeight: remainingH, engine: engine)
            columnRects.append((focusedCol, NSRect(x: outerPad, y: y, width: fullW, height: colH), true))
            frame = NSRect(x: 0, y: 0, width: viewportSize.width, height: max(viewportSize.height, y + colH + outerPad))
        } else {
            // Landscape zoomed: 32pt vertical sibling rails on left, focused column fills board width
            var x = outerPad
            let railH = max(200, viewportSize.height - outerPad * 2)
            for sibIdx in siblings {
                let rect = NSRect(x: x, y: outerPad, width: railWidth, height: railH)
                railTargets.append(RailHitTarget(rect: rect, colIndex: sibIdx))
                x += railWidth + railGap
            }
            if !siblings.isEmpty {
                x += 6 // gentle breathing room before expanded focused column
            }
            let expandedW = max(400, viewportSize.width - x - outerPad)
            let colH = layoutSingleColumn(colIdx: focusedCol, origin: NSPoint(x: x, y: outerPad), width: expandedW, minHeight: railH, engine: engine)
            let finalH = max(viewportSize.height, colH + outerPad * 2)
            // Stretch sibling rails to match focused column height
            let stretchedRailH = finalH - outerPad * 2
            railTargets = railTargets.map {
                RailHitTarget(rect: NSRect(x: $0.rect.minX, y: $0.rect.minY, width: $0.rect.width, height: stretchedRailH), colIndex: $0.colIndex)
            }
            columnRects.append((focusedCol, NSRect(x: x, y: outerPad, width: expandedW, height: max(stretchedRailH, colH)), true))
            frame = NSRect(x: 0, y: 0, width: max(viewportSize.width, x + expandedW + outerPad), height: finalH)
        }
    }

    private func layoutSingleColumn(colIdx: Int, origin: NSPoint, width: CGFloat, minHeight: CGFloat, engine: ThunkEngine) -> CGFloat {
        let rows = engine.visibleRows(for: colIdx)
        var y = origin.y + colPadY

        // Header row
        let headerRect = NSRect(x: origin.x + 8, y: y, width: width - 16, height: headerHeight)
        let headerStemRect = NSRect(x: headerRect.minX + 10, y: headerRect.minY, width: 16, height: headerHeight)
        let headerTextRect = NSRect(x: headerStemRect.maxX + 8, y: headerRect.minY + 9, width: headerRect.width - 42, height: 22)
        rowTargets.append(RowHitTarget(rect: headerRect, stemRect: headerStemRect, textRect: headerTextRect, colIndex: colIdx, entryIndex: nil, isHeader: true))
        y += headerHeight + 12

        let editingNow: Bool = {
            if case .edit = engine.mode { return true }
            return false
        }()

        // Item rows
        for row in rows.dropFirst() {
            guard let item = row.item, let eIdx = row.entryIndex else { continue }
            let indentPx = CGFloat(item.indent) * indentStep
            let stemX = origin.x + colPadX + indentPx
            let textX = stemX + 20
            let rightReserve: CGFloat = row.isFolded ? 50 : 14
            let textW = max(80, origin.x + width - textX - rightReserve)

            let isThisEditing = editingNow && engine.selection.colIndex == colIdx && engine.selection.entryIndex == eIdx
            let measureText: String
            if isThisEditing, let editor = controller?.editorTextView {
                measureText = editor.string.isEmpty ? " " : editor.string
            } else {
                measureText = item.text.isEmpty ? " " : item.text
            }

            let textH = measureWrappedHeight(text: measureText, font: Typography.uiRegular, width: textW)
            let rowH = max(32, ceil(textH) + rowPadY * 2)
            let rowRect = NSRect(x: origin.x + 8, y: y, width: width - 16, height: rowH)
            let stemRect = NSRect(x: stemX - 1, y: y, width: 18, height: rowH)
            let textRect = NSRect(x: textX, y: y + rowPadY, width: textW, height: max(19, ceil(textH) + 2))

            rowTargets.append(RowHitTarget(rect: rowRect, stemRect: stemRect, textRect: textRect, colIndex: colIdx, entryIndex: eIdx, isHeader: false))
            y += rowH + 3
        }

        y += colPadY
        return max(minHeight, y - origin.y)
    }

    private func measureWrappedHeight(text: String, font: NSFont, width: CGFloat) -> CGFloat {
        let para = NSMutableParagraphStyle()
        para.lineHeightMultiple = 1.32
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .paragraphStyle: para]
        let rect = (text as NSString).boundingRect(
            with: NSSize(width: width, height: 10_000),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: attrs
        )
        // Account for trailing newline in editor
        let extraLine: CGFloat = text.hasSuffix("\n") ? (font.ascender - font.descender + 4) : 0
        return max(19, rect.height + extraLine)
    }

    func targetRectForSelection(_ sel: Selection) -> RowHitTarget? {
        rowTargets.first { $0.colIndex == sel.colIndex && $0.entryIndex == sel.entryIndex }
    }

    func scrollSelectionIntoView() {
        guard let sel = controller?.engine.selection,
              let target = targetRectForSelection(sel) else { return }
        let padded = target.rect.insetBy(dx: -24, dy: -28)
        scrollToVisible(padded)
    }

    // MARK: Drawing (Studio Mineral Ceramic GUI)

    override func draw(_ dirtyRect: NSRect) {
        Palette.canvas.setFill()
        dirtyRect.fill()

        guard let engine = controller?.engine else { return }

        // Empty filter state
        if columnRects.isEmpty && railTargets.isEmpty {
            let msg = "no matching threads for \"\(engine.filterQuery)\""
            let attrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoMedium,
                .foregroundColor: Palette.meta
            ]
            let size = (msg as NSString).size(withAttributes: attrs)
            let pt = NSPoint(x: (bounds.width - size.width) / 2, y: 72)
            (msg as NSString).draw(at: pt, withAttributes: attrs)
            return
        }

        // Draw zoom sibling rails
        for rail in railTargets {
            drawSiblingRail(rail, engine: engine)
        }

        // Draw ceramic thread slabs (18pt radius, tonal stepping, soft elevation, top sheen — zero box borders!)
        for colInfo in columnRects {
            let slabRadius: CGFloat = 18
            let path = NSBezierPath(roundedRect: colInfo.rect, xRadius: slabRadius, yRadius: slabRadius)

            NSGraphicsContext.saveGraphicsState()
            let shadow = NSShadow()
            shadow.shadowColor = Palette.shadowColor.withAlphaComponent(colInfo.isFocused ? (Palette.active.isDark ? 0.36 : 0.13) : (Palette.active.isDark ? 0.22 : 0.075))
            shadow.shadowBlurRadius = colInfo.isFocused ? 18 : 10
            shadow.shadowOffset = NSSize(width: 0, height: colInfo.isFocused ? -6 : -3)
            shadow.set()
            let bg = colInfo.isFocused ? Palette.surfaceRaised : Palette.surface
            bg.setFill()
            path.fill()
            NSGraphicsContext.restoreGraphicsState()

            // Warm top-left studio glow on focused ceramic slab (true radial CGGradient, zero edge seam)
            if colInfo.isFocused, let cg = NSGraphicsContext.current?.cgContext {
                NSGraphicsContext.saveGraphicsState()
                path.addClip()
                let colors = [Palette.studioGlow.cgColor, Palette.studioGlow.withAlphaComponent(0.0).cgColor] as CFArray
                let locations: [CGFloat] = [0.0, 1.0]
                if let radGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: locations) {
                    let center = CGPoint(x: colInfo.rect.minX + 72, y: colInfo.rect.minY + 28)
                    cg.drawRadialGradient(radGrad, startCenter: center, startRadius: 0, endCenter: center, endRadius: 210, options: [])
                }
                NSGraphicsContext.restoreGraphicsState()
            }

            // Hairline top ceramic sheen
            MineralDraw.drawTopSheen(in: colInfo.rect, radius: slabRadius)

            // Subtle header-to-outline hairline gradient rule
            let ruleY = colInfo.rect.minY + colPadY + headerHeight + 5
            let ruleRect = NSRect(x: colInfo.rect.minX + 16, y: ruleY, width: max(0, colInfo.rect.width - 32), height: 1.0)
            if let ruleGrad = NSGradient(colorsAndLocations:
                (Palette.strokeSubtle.withAlphaComponent(0.0), 0.0),
                (Palette.strokeSubtle.withAlphaComponent(0.85), 0.15),
                (Palette.strokeSubtle.withAlphaComponent(0.85), 0.85),
                (Palette.strokeSubtle.withAlphaComponent(0.0), 1.0)
            ) {
                ruleGrad.draw(in: ruleRect, angle: 0)
            }
        }

        // Draw rows
        let editingNow: Bool = {
            if case .edit = engine.mode { return true }
            return false
        }()

        for target in rowTargets {
            let isFocusedCol = (target.colIndex == engine.selection.colIndex)
            let isSelected = isFocusedCol && (target.entryIndex == engine.selection.entryIndex)
            let isEditingThis = isSelected && editingNow

            if isEditingThis {
                let wellRect = target.rect.insetBy(dx: 0, dy: 0.5)
                MineralDraw.drawRecessedWell(in: wellRect, radius: 11, focusRing: Palette.accent)
            } else if isSelected {
                let rowPath = NSBezierPath(roundedRect: target.rect, xRadius: 11, yRadius: 11)
                Palette.rowActive.setFill()
                rowPath.fill()
                // Crisp subtle left selection pip
                let pipH: CGFloat = min(16, target.rect.height - 10)
                let pipRect = NSRect(x: target.rect.minX + 3, y: target.rect.midY - pipH / 2, width: 2.5, height: pipH)
                Palette.accent.setFill()
                NSBezierPath(roundedRect: pipRect, xRadius: 1.25, yRadius: 1.25).fill()
            }

            let col = engine.document.columns[target.colIndex]
            if target.isHeader {
                drawColumnHeader(col: col, target: target, isFocusedCol: isFocusedCol, isEditing: isEditingThis)
            } else if let eIdx = target.entryIndex,
                      eIdx < col.entries.count,
                      case .item(let bullet) = col.entries[eIdx] {
                let visRows = engine.visibleRows(for: target.colIndex)
                let visRow = visRows.first(where: { $0.entryIndex == eIdx })
                drawBulletRow(
                    bullet: bullet,
                    target: target,
                    isFocusedCol: isFocusedCol,
                    isEditing: isEditingThis,
                    isFolded: visRow?.isFolded ?? false,
                    hiddenCount: visRow?.hiddenDescendantCount ?? 0,
                    hasChildren: visRow?.hasChildren ?? false
                )
            }
        }
    }

    private func drawSiblingRail(_ rail: RailHitTarget, engine: ThunkEngine) {
        guard rail.colIndex < engine.document.columns.count else { return }
        let col = engine.document.columns[rail.colIndex]
        let railRadius: CGFloat = 14
        let path = NSBezierPath(roundedRect: rail.rect, xRadius: railRadius, yRadius: railRadius)
        Palette.surfaceSubtle.setFill()
        path.fill()
        MineralDraw.drawTopSheen(in: rail.rect, radius: railRadius)

        if isPortraitLayout {
            MineralDraw.drawStem(col.stem, centeredIn: NSRect(x: rail.rect.minX + 10, y: rail.rect.midY - 8, width: 14, height: 16), mini: true)
            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.railLabel,
                .foregroundColor: Palette.contentSec
            ]
            let sz = (col.title as NSString).size(withAttributes: titleAttrs)
            (col.title as NSString).draw(at: NSPoint(x: rail.rect.minX + 30, y: floor(rail.rect.midY - sz.height / 2)), withAttributes: titleAttrs)
            return
        }

        // Vector stem centered at top
        MineralDraw.drawStem(col.stem, centeredIn: NSRect(x: rail.rect.midX - 7, y: rail.rect.minY + 14, width: 14, height: 16), mini: true)

        // Rotated column title (vertical ceramic rail)
        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: Typography.railLabel,
            .foregroundColor: Palette.contentSec
        ]
        let titleText = (col.isInbox ? "Inbox" : (col.title.isEmpty ? "Untitled" : col.title)) as NSString
        let maxTextW = max(40, rail.rect.height - 72)

        NSGraphicsContext.saveGraphicsState()
        let xform = NSAffineTransform()
        xform.translateX(by: rail.rect.midX + 8, yBy: rail.rect.minY + 42)
        xform.rotate(byDegrees: 90)
        xform.concat()
        titleText.draw(
            with: NSRect(x: 0, y: 0, width: maxTextW, height: 16),
            options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine],
            attributes: titleAttrs
        )
        NSGraphicsContext.restoreGraphicsState()

        // Item count badge at bottom
        let itemCount = col.entries.reduce(0) { $0 + ($1.item != nil ? 1 : 0) }
        if itemCount > 0 {
            let countStr = "\(itemCount)" as NSString
            let countAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoTiny,
                .foregroundColor: Palette.meta
            ]
            let sz = countStr.size(withAttributes: countAttrs)
            countStr.draw(at: NSPoint(x: rail.rect.midX - sz.width / 2, y: rail.rect.maxY - sz.height - 12), withAttributes: countAttrs)
        }
    }

    private func drawColumnHeader(col: ThreadColumn, target: RowHitTarget, isFocusedCol: Bool, isEditing: Bool) {
        // Drawn vector physical stem
        MineralDraw.drawStem(col.stem, centeredIn: NSRect(x: target.stemRect.minX, y: target.rect.midY - 9, width: 14, height: 18), mini: false)

        // Right side: optional triage capsule + subtle tabular item count
        var rightEdge = target.rect.maxX - 10
        if let tag = col.triage {
            let tagAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoTiny,
                .foregroundColor: tag.color
            ]
            let tagStr = tag.rawValue as NSString
            let sz = tagStr.size(withAttributes: tagAttrs)
            let pillW = sz.width + 14
            let pillH = sz.height + 6
            let pillRect = NSRect(
                x: rightEdge - pillW,
                y: floor(target.rect.midY - pillH / 2),
                width: pillW,
                height: pillH
            )
            let pillPath = NSBezierPath(roundedRect: pillRect, xRadius: pillH / 2, yRadius: pillH / 2)
            tag.pillBackground.setFill()
            pillPath.fill()
            tagStr.draw(at: NSPoint(x: pillRect.minX + 7, y: pillRect.minY + floor((pillH - sz.height) / 2)), withAttributes: tagAttrs)
            rightEdge = pillRect.minX - 8
        } else {
            let itemCount = col.entries.reduce(0) { $0 + ($1.item != nil ? 1 : 0) }
            if itemCount > 0 {
                let countStr = "\(itemCount)" as NSString
                let countAttrs: [NSAttributedString.Key: Any] = [
                    .font: Typography.monoTiny,
                    .foregroundColor: Palette.meta
                ]
                let sz = countStr.size(withAttributes: countAttrs)
                let chipW = max(20, sz.width + 10)
                let chipH: CGFloat = 18
                let chipRect = NSRect(x: rightEdge - chipW, y: floor(target.rect.midY - chipH / 2), width: chipW, height: chipH)
                let chipPath = NSBezierPath(roundedRect: chipRect, xRadius: chipH / 2, yRadius: chipH / 2)
                Palette.wellBg.setFill()
                chipPath.fill()
                countStr.draw(at: NSPoint(x: chipRect.midX - sz.width / 2, y: chipRect.minY + floor((chipH - sz.height) / 2)), withAttributes: countAttrs)
                rightEdge = chipRect.minX - 8
            }
        }

        if !isEditing {
            let titleColor = isFocusedCol ? Palette.content : Palette.contentSec
            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.columnTitle,
                .foregroundColor: titleColor,
                .kern: -0.3
            ]
            let displayTitle = col.isInbox ? "Inbox" : (col.title.isEmpty ? "Untitled" : col.title)
            let titleSize = (displayTitle as NSString).size(withAttributes: titleAttrs)
            let titleRect = NSRect(
                x: target.textRect.minX,
                y: floor(target.rect.midY - titleSize.height / 2),
                width: max(40, rightEdge - target.textRect.minX),
                height: titleSize.height + 2
            )
            (displayTitle as NSString).draw(
                with: titleRect,
                options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine],
                attributes: titleAttrs
            )
        }
    }

    private func drawBulletRow(
        bullet: BulletItem,
        target: RowHitTarget,
        isFocusedCol: Bool,
        isEditing: Bool,
        isFolded: Bool,
        hiddenCount: Int,
        hasChildren: Bool
    ) {
        let firstLineMidY = target.rect.minY + rowPadY + 9
        let stemBox = NSRect(x: target.stemRect.minX, y: firstLineMidY - 8, width: 16, height: 16)

        if let stem = bullet.stem {
            MineralDraw.drawStem(stem, centeredIn: stemBox, mini: true)
        } else if hasChildren {
            let glyph = isFolded ? "▸" : "▾"
            let glyphAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoSmall,
                .foregroundColor: Palette.meta
            ]
            let sz = (glyph as NSString).size(withAttributes: glyphAttrs)
            (glyph as NSString).draw(at: NSPoint(x: stemBox.midX - sz.width / 2, y: stemBox.midY - sz.height / 2 - 0.5), withAttributes: glyphAttrs)
        } else {
            // Subtle ceramic idle dot
            let d: CGFloat = 4.5
            Palette.meta.withAlphaComponent(0.55).setFill()
            NSBezierPath(ovalIn: NSRect(x: stemBox.midX - d / 2, y: stemBox.midY - d / 2, width: d, height: d)).fill()
        }

        // Subtle vertical hierarchy guide for indented items
        if bullet.indent > 0 {
            let guideX = target.stemRect.minX - indentStep + 7.5
            Palette.strokeSubtle.withAlphaComponent(0.75).setFill()
            NSRect(x: guideX, y: target.rect.minY, width: 1, height: target.rect.height).fill()
        }

        // Item text (hidden while inline NSTextView overlay covers it)
        if !isEditing {
            let para = NSMutableParagraphStyle()
            para.lineHeightMultiple = 1.32
            let textColor: NSColor
            if bullet.stem == .done {
                textColor = Palette.meta
            } else {
                textColor = isFocusedCol ? Palette.content : Palette.contentSec
            }
            var attrs: [NSAttributedString.Key: Any] = [
                .font: Typography.uiRegular,
                .foregroundColor: textColor,
                .paragraphStyle: para
            ]
            if bullet.stem == .done {
                attrs[.strikethroughStyle] = NSUnderlineStyle.single.rawValue
                attrs[.strikethroughColor] = Palette.meta.withAlphaComponent(0.55)
            }
            (bullet.text as NSString).draw(
                with: target.textRect,
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: attrs
            )
        }

        // Folded child count capsule: "▸ N" inside recessed well
        if isFolded && hiddenCount > 0 {
            let badgeText = "▸ \(hiddenCount)" as NSString
            let badgeAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoTiny,
                .foregroundColor: Palette.contentSec
            ]
            let sz = badgeText.size(withAttributes: badgeAttrs)
            let pillH: CGFloat = 18
            let pillW = sz.width + 12
            let pillRect = NSRect(
                x: target.rect.maxX - pillW - 8,
                y: floor(firstLineMidY - pillH / 2),
                width: pillW,
                height: pillH
            )
            let pillPath = NSBezierPath(roundedRect: pillRect, xRadius: pillH / 2, yRadius: pillH / 2)
            Palette.wellBg.setFill()
            pillPath.fill()
            badgeText.draw(at: NSPoint(x: pillRect.minX + 6, y: pillRect.minY + floor((pillH - sz.height) / 2)), withAttributes: badgeAttrs)
        }
    }

    // MARK: Mouse Interaction

    override func mouseDown(with event: NSEvent) {
        guard let controller else { return }
        let pt = convert(event.locationInWindow, from: nil)

        // Check sibling zoom rails first
        for rail in railTargets where rail.rect.contains(pt) {
            controller.handleRailClick(colIndex: rail.colIndex)
            return
        }

        // Check row hit targets
        for target in rowTargets where target.rect.contains(pt) {
            if !target.isHeader && target.stemRect.contains(pt) {
                controller.handleStemClick(colIndex: target.colIndex, entryIndex: target.entryIndex)
                return
            }
            if event.clickCount >= 2 {
                controller.handleRowDoubleClick(colIndex: target.colIndex, entryIndex: target.entryIndex)
            } else {
                controller.handleRowSingleClick(colIndex: target.colIndex, entryIndex: target.entryIndex)
            }
            return
        }

        // Clicking empty space in a column focuses that column
        for colInfo in columnRects where colInfo.rect.contains(pt) {
            controller.handleColumnBackgroundClick(colIndex: colInfo.colIndex)
            return
        }
    }

    // MARK: Keyboard-First NAV Mode

    override func keyDown(with event: NSEvent) {
        guard let controller else {
            super.keyDown(with: event)
            return
        }
        if !controller.handleNavKeyEvent(event) {
            super.keyDown(with: event)
        }
    }
}

// MARK: - Top Bar & Command Suggestion Strip

final class ThunkTopBarView: NSView {
    override var isFlipped: Bool { true }
    weak var controller: ThunkAppController?

    private var phaseChipRect: NSRect = .zero
    private var paletteChipRect: NSRect = .zero

    override func draw(_ dirtyRect: NSRect) {
        Palette.canvas.setFill()
        dirtyRect.fill()

        guard let controller else { return }
        let engine = controller.engine

        let midY = bounds.height / 2

        // Brand mark: recessed ceramic well dot (.dg-brand-mark)
        let markSize: CGFloat = 24
        let markRect = NSRect(x: 18, y: floor(midY - markSize / 2), width: markSize, height: markSize)
        MineralDraw.drawRecessedWell(in: markRect, radius: markSize / 2)
        let dotSize: CGFloat = 9
        Palette.accent.setFill()
        NSBezierPath(ovalIn: NSRect(x: markRect.midX - dotSize / 2, y: markRect.midY - dotSize / 2, width: dotSize, height: dotSize)).fill()

        // Wordmark: "Thunk" in Instrument Sans display (GUI capitalization)
        let brandAttrs: [NSAttributedString.Key: Any] = [
            .font: Typography.brandWordmark,
            .foregroundColor: Palette.content,
            .kern: -0.35
        ]
        let brandStr = "Thunk" as NSString
        let brandSize = brandStr.size(withAttributes: brandAttrs)
        let brandX = markRect.maxX + 10
        brandStr.draw(at: NSPoint(x: brandX, y: floor(midY - brandSize.height / 2) - 0.5), withAttributes: brandAttrs)

        // Recessed week + thread count pill
        let threadCount = engine.document.columns.count
        let weekDisplay = engine.document.weekId.uppercased()
        let metaText = bounds.width < 560
            ? "\(weekDisplay) · \(threadCount)t"
            : "\(weekDisplay) · \(threadCount) \(threadCount == 1 ? "thread" : "threads")"
        let metaAttrs: [NSAttributedString.Key: Any] = [
            .font: Typography.monoSmall,
            .foregroundColor: Palette.contentSec
        ]
        let metaStr = metaText as NSString
        let metaSize = metaStr.size(withAttributes: metaAttrs)
        let metaPillH: CGFloat = 24
        let metaPillW = metaSize.width + 18
        let metaPillRect = NSRect(x: brandX + brandSize.width + 12, y: floor(midY - metaPillH / 2), width: metaPillW, height: metaPillH)
        MineralDraw.drawRecessedWell(in: metaPillRect, radius: metaPillH / 2)
        metaStr.draw(at: NSPoint(x: metaPillRect.minX + 9, y: metaPillRect.minY + floor((metaPillH - metaSize.height) / 2)), withAttributes: metaAttrs)

        // Right controls: Mode pill · Palette chip (⌥⇧P) · Phase switcher chip (t)
        let modeLabel: String
        let modeColor: NSColor
        switch engine.mode {
        case .nav:
            if engine.pendingDeleteKey {
                modeLabel = "d…"
                modeColor = Palette.stemError
            } else {
                modeLabel = "Nav"
                modeColor = Palette.accent
            }
        case .edit:
            modeLabel = "Edit"
            modeColor = Palette.stemWorking
        case .filter:
            modeLabel = "Filter"
            modeColor = Palette.stemBlocked
        case .command:
            modeLabel = "Command"
            modeColor = Palette.stemDone
        }

        let modeAttrs: [NSAttributedString.Key: Any] = [
            .font: Typography.monoSmall,
            .foregroundColor: modeColor
        ]
        let modeStr = modeLabel as NSString
        let modeSize = modeStr.size(withAttributes: modeAttrs)
        let chipH: CGFloat = 24
        let modeW = modeSize.width + 16
        let modeRect = NSRect(x: bounds.width - modeW - 18, y: floor(midY - chipH / 2), width: modeW, height: chipH)
        let modePath = NSBezierPath(roundedRect: modeRect, xRadius: chipH / 2, yRadius: chipH / 2)
        modeColor.withAlphaComponent(Palette.active.isDark ? 0.16 : 0.12).setFill()
        modePath.fill()
        modeStr.draw(at: NSPoint(x: modeRect.minX + 8, y: modeRect.minY + floor((chipH - modeSize.height) / 2)), withAttributes: modeAttrs)

        var rightCursor = modeRect.minX - 8

        // Clickable Phase switcher chip ("dusk" / "day" / "blue hour")
        let phaseLabel = Palette.currentPhase.label as NSString
        let phaseAttrs: [NSAttributedString.Key: Any] = [
            .font: Typography.monoSmall,
            .foregroundColor: Palette.contentSec
        ]
        let phaseSize = phaseLabel.size(withAttributes: phaseAttrs)
        let phaseW = phaseSize.width + 26
        phaseChipRect = NSRect(x: rightCursor - phaseW, y: floor(midY - chipH / 2), width: phaseW, height: chipH)
        let phasePath = NSBezierPath(roundedRect: phaseChipRect, xRadius: chipH / 2, yRadius: chipH / 2)
        Palette.surfaceSubtle.setFill()
        phasePath.fill()
        MineralDraw.drawTopSheen(in: phaseChipRect, radius: chipH / 2)
        // Phase swatch dot
        let swSize: CGFloat = 7
        Palette.accent.setFill()
        NSBezierPath(ovalIn: NSRect(x: phaseChipRect.minX + 9, y: phaseChipRect.midY - swSize / 2, width: swSize, height: swSize)).fill()
        phaseLabel.draw(at: NSPoint(x: phaseChipRect.minX + 20, y: phaseChipRect.minY + floor((chipH - phaseSize.height) / 2)), withAttributes: phaseAttrs)
        rightCursor = phaseChipRect.minX - 8

        // Clickable Command Palette chip ("⌥⇧P") on medium+ widths
        if bounds.width >= 540 {
            let palStr = "⌥⇧P" as NSString
            let palAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoSmall,
                .foregroundColor: Palette.meta
            ]
            let palSize = palStr.size(withAttributes: palAttrs)
            let palW = palSize.width + 16
            paletteChipRect = NSRect(x: rightCursor - palW, y: floor(midY - chipH / 2), width: palW, height: chipH)
            let palPath = NSBezierPath(roundedRect: paletteChipRect, xRadius: chipH / 2, yRadius: chipH / 2)
            Palette.surfaceSubtle.setFill()
            palPath.fill()
            MineralDraw.drawTopSheen(in: paletteChipRect, radius: chipH / 2)
            palStr.draw(at: NSPoint(x: paletteChipRect.minX + 8, y: paletteChipRect.minY + floor((chipH - palSize.height) / 2)), withAttributes: palAttrs)
            rightCursor = paletteChipRect.minX - 10
        } else {
            paletteChipRect = .zero
        }

        // Center-left: active filter badge, zoom badge, or transient status toast (strictly clipped)
        var statusX = metaPillRect.maxX + 12
        let badgeLimit = rightCursor - 8

        if !engine.filterQuery.isEmpty && engine.mode == .nav {
            let fBadge = "/ \(engine.filterQuery)" as NSString
            let fAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoSmall,
                .foregroundColor: Palette.accent
            ]
            let fSize = fBadge.size(withAttributes: fAttrs)
            if statusX + fSize.width <= badgeLimit {
                fBadge.draw(at: NSPoint(x: statusX, y: floor(midY - fSize.height / 2)), withAttributes: fAttrs)
                statusX += fSize.width + 12
            }
        }
        if engine.isZoomed {
            let zBadge = "Zoom" as NSString
            let zAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoSmall,
                .foregroundColor: Palette.stemWorking
            ]
            let zSize = zBadge.size(withAttributes: zAttrs)
            if statusX + zSize.width <= badgeLimit {
                zBadge.draw(at: NSPoint(x: statusX, y: floor(midY - zSize.height / 2)), withAttributes: zAttrs)
                statusX += zSize.width + 12
            }
        }
        if let msg = engine.statusMessage, badgeLimit > statusX + 24 {
            let mStyle = NSMutableParagraphStyle()
            mStyle.lineBreakMode = .byTruncatingTail
            let mAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoSmall,
                .foregroundColor: Palette.stemDone,
                .paragraphStyle: mStyle
            ]
            let mSize = (msg as NSString).size(withAttributes: mAttrs)
            let mRect = NSRect(x: statusX, y: floor(midY - mSize.height / 2), width: badgeLimit - statusX, height: mSize.height + 2)
            (msg as NSString).draw(in: mRect, withAttributes: mAttrs)
        } else if engine.mode == .nav && bounds.width >= 1040 {
            let hint = "hjkl Nav · HJKL Move · t Phase · u Undo" as NSString
            let hintAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoSmall,
                .foregroundColor: Palette.meta.withAlphaComponent(0.8)
            ]
            let hSize = hint.size(withAttributes: hintAttrs)
            let hintX = badgeLimit - hSize.width
            if hintX > statusX + 16 {
                hint.draw(at: NSPoint(x: hintX, y: floor(midY - hSize.height / 2)), withAttributes: hintAttrs)
            }
        }

        // Subtle bottom gradient hairline rule
        let ruleRect = NSRect(x: 18, y: bounds.height - 1, width: max(0, bounds.width - 36), height: 1)
        if let grad = NSGradient(colorsAndLocations:
            (Palette.strokeSubtle.withAlphaComponent(0.0), 0.0),
            (Palette.strokeSubtle, 0.12),
            (Palette.strokeSubtle, 0.88),
            (Palette.strokeSubtle.withAlphaComponent(0.0), 1.0)
        ) {
            grad.draw(in: ruleRect, angle: 0)
        }
    }

    override func mouseDown(with event: NSEvent) {
        let pt = convert(event.locationInWindow, from: nil)
        if phaseChipRect.contains(pt) {
            controller?.cyclePhase()
            return
        }
        if paletteChipRect.contains(pt) {
            controller?.handlePaletteNotification()
            return
        }
    }
}

final class ThunkBarContainerView: NSView {
    override var isFlipped: Bool { true }
    var prefixSymbol: String = "/"
    var suggestions: [(title: String, detail: String)] = []
    var selectedSuggestionIndex: Int = 0
    var onClickSuggestion: ((Int) -> Void)?

    override func draw(_ dirtyRect: NSRect) {
        Palette.canvas.setFill()
        dirtyRect.fill()

        // Carved ceramic well for filter / command input
        let inputWell = NSRect(x: 18, y: 8, width: max(120, bounds.width - 36), height: 34)
        MineralDraw.drawRecessedWell(in: inputWell, radius: 12, focusRing: Palette.accent.withAlphaComponent(0.45))

        // Prefix symbol ("/" or ":")
        let prefixAttrs: [NSAttributedString.Key: Any] = [
            .font: Typography.monoMedium,
            .foregroundColor: Palette.accent
        ]
        let pSize = (prefixSymbol as NSString).size(withAttributes: prefixAttrs)
        (prefixSymbol as NSString).draw(at: NSPoint(x: inputWell.minX + 14, y: floor(inputWell.midY - pSize.height / 2)), withAttributes: prefixAttrs)

        // Suggestions list below input well
        var y: CGFloat = 50
        for (idx, item) in suggestions.enumerated() {
            let rowRect = NSRect(x: 18, y: y, width: max(120, bounds.width - 36), height: 28)
            if idx == selectedSuggestionIndex {
                let p = NSBezierPath(roundedRect: rowRect, xRadius: 10, yRadius: 10)
                Palette.surfaceRaised.setFill()
                p.fill()
                MineralDraw.drawTopSheen(in: rowRect, radius: 10)
            }
            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoMedium,
                .foregroundColor: idx == selectedSuggestionIndex ? Palette.content : Palette.contentSec
            ]
            let tSize = (item.title as NSString).size(withAttributes: titleAttrs)
            (item.title as NSString).draw(at: NSPoint(x: rowRect.minX + 14, y: floor(rowRect.midY - tSize.height / 2)), withAttributes: titleAttrs)

            let detailAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoSmall,
                .foregroundColor: Palette.meta
            ]
            let dSize = (item.detail as NSString).size(withAttributes: detailAttrs)
            (item.detail as NSString).draw(at: NSPoint(x: rowRect.minX + 170, y: floor(rowRect.midY - dSize.height / 2)), withAttributes: detailAttrs)
            y += 28
        }

        // Bottom hairline rule
        let ruleRect = NSRect(x: 18, y: bounds.height - 1, width: max(0, bounds.width - 36), height: 1)
        Palette.strokeSubtle.withAlphaComponent(0.75).setFill()
        ruleRect.fill()
    }

    override func mouseDown(with event: NSEvent) {
        let pt = convert(event.locationInWindow, from: nil)
        guard pt.y >= 50 else { return }
        let idx = Int((pt.y - 50) / 28)
        if idx >= 0 && idx < suggestions.count {
            onClickSuggestion?(idx)
        }
    }
}

// MARK: - Borderless Floating Panel (Dictation-Compatible, NO .nonactivatingPanel)

final class ThunkPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

// MARK: - Main App Controller

final class ThunkAppController: NSObject, NSApplicationDelegate {
    let store: ScratchFileStore
    let foldStore: FoldStore
    var engine: ThunkEngine

    var panel: ThunkPanel!
    var rootView: NSView!
    var topBarView: ThunkTopBarView!
    var barContainerView: ThunkBarContainerView!
    var barTextField: ThunkBarTextField!
    var scrollView: NSScrollView!
    var boardView: ThunkBoardView!
    var editorTextView: ThunkEditorTextView!

    private var prevApp: NSRunningApplication?
    private var statusClearWorkItem: DispatchWorkItem?
    private var pendingDeleteResetItem: DispatchWorkItem?
    private var pendingExternalReload: Bool = false

    private var toggleNotifyToken: Int32 = 0
    private var captureNotifyToken: Int32 = 0
    private var showNotifyToken: Int32 = 0
    private var paletteNotifyToken: Int32 = 0

    private let startAction: String?

    init(startAction: String?) {
        self.startAction = startAction
        self.store = ScratchFileStore()
        self.foldStore = FoldStore()
        Palette.currentPhase = self.foldStore.phase
        let doc = store.loadCurrent()
        let folds = foldStore.foldedKeys(for: doc.weekId)
        self.engine = ThunkEngine(document: doc, foldedKeys: folds)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        installEditMenu()
        buildUI()
        registerDarwinNotifications()

        store.onExternalChange = { [weak self] updatedDoc in
            self?.handleExternalDiskReload(updatedDoc)
        }
        store.startWatching()

        if let action = startAction {
            switch action {
            case "--show", "--toggle":
                showPanel(capture: false)
            case "--capture":
                showPanel(capture: true)
            case "--palette":
                handlePaletteNotification()
            default:
                break
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        if case .edit(let isNew) = engine.mode {
            _ = engine.commitEdit(text: editorTextView.string, isNew: isNew)
        }
        store.flushPendingSave(document: engine.document)
        foldStore.setFoldedKeys(engine.foldedKeys, for: engine.document.weekId)
        store.stopWatching()
    }

    // Essential for Cmd+C / Cmd+V / Cmd+X / Cmd+A / Hex synthetic paste in programmatic AppKit apps
    private func installEditMenu() {
        let mainMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        let editMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        mainMenu.addItem(editMenuItem)

        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu

        NSApp.mainMenu = mainMenu
    }

    private func buildUI() {
        // NOTE: Intentionally omit .nonactivatingPanel so macOS Dictation, Voice Control, and IMEs work!
        panel = ThunkPanel(
            contentRect: NSRect(x: 0, y: 0, width: 1200, height: 680),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false

        rootView = NSView(frame: NSRect(x: 0, y: 0, width: 1200, height: 680))
        rootView.wantsLayer = true
        rootView.layer?.backgroundColor = Palette.canvas.cgColor
        rootView.layer?.cornerRadius = 22
        rootView.layer?.borderWidth = 1.0
        rootView.layer?.borderColor = Palette.strokeSubtle.cgColor
        rootView.layer?.masksToBounds = true
        panel.contentView = rootView
        panel.appearance = NSAppearance(named: Palette.active.isDark ? .darkAqua : .aqua)

        topBarView = ThunkTopBarView(frame: .zero)
        topBarView.controller = self
        rootView.addSubview(topBarView)

        barContainerView = ThunkBarContainerView(frame: .zero)
        barContainerView.isHidden = true
        barContainerView.onClickSuggestion = { [weak self] idx in
            self?.barContainerView.selectedSuggestionIndex = idx
            self?.executeSelectedSuggestion()
        }
        rootView.addSubview(barContainerView)

        barTextField = ThunkBarTextField(frame: .zero)
        barTextField.onChange = { [weak self] text in
            self?.handleBarInputChanged(text)
        }
        barTextField.onSubmit = { [weak self] text in
            self?.handleBarSubmit(text)
        }
        barTextField.onEscape = { [weak self] in
            self?.handleBarEscape()
        }
        barTextField.onMoveSuggestion = { [weak self] delta in
            self?.moveCommandSuggestion(delta: delta)
        }
        barTextField.onCompleteSuggestion = { [weak self] in
            self?.completeCommandSuggestion()
        }
        barContainerView.addSubview(barTextField)

        scrollView = NSScrollView(frame: .zero)
        scrollView.drawsBackground = true
        scrollView.backgroundColor = Palette.canvas
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        rootView.addSubview(scrollView)

        boardView = ThunkBoardView(frame: .zero)
        boardView.controller = self
        scrollView.documentView = boardView

        // Single reusable NSTextView overlay for EDIT mode
        editorTextView = ThunkEditorTextView(frame: .zero)
        editorTextView.isRichText = false
        editorTextView.importsGraphics = false
        editorTextView.allowsUndo = true
        editorTextView.isAutomaticQuoteSubstitutionEnabled = false
        editorTextView.isAutomaticDashSubstitutionEnabled = false
        editorTextView.isAutomaticTextReplacementEnabled = false
        editorTextView.drawsBackground = true
        editorTextView.backgroundColor = Palette.rowEditing
        editorTextView.textColor = Palette.content
        editorTextView.insertionPointColor = Palette.accent
        editorTextView.selectedTextAttributes = [
            .backgroundColor: Palette.accent.withAlphaComponent(0.32),
            .foregroundColor: Palette.content
        ]
        editorTextView.textContainerInset = NSSize(width: 0, height: 0)
        editorTextView.textContainer?.lineFragmentPadding = 0
        editorTextView.isVerticallyResizable = true
        editorTextView.isHorizontallyResizable = false
        editorTextView.textContainer?.widthTracksTextView = true
        editorTextView.isHidden = true

        editorTextView.onCommitAndNext = { [weak self] text in
            self?.handleEditorCommitAndNext(text)
        }
        editorTextView.onCommitAndExit = { [weak self] text in
            self?.handleEditorCommitAndExit(text)
        }
        editorTextView.onIndent = { [weak self] in
            self?.handleEditorIndent(demote: true)
        }
        editorTextView.onOutdent = { [weak self] in
            self?.handleEditorIndent(demote: false)
        }
        editorTextView.onMultilinePaste = { [weak self] lines, prefix, suffix in
            self?.handleEditorMultilinePaste(lines: lines, prefix: prefix, suffix: suffix)
        }
        editorTextView.onTextHeightChanged = { [weak self] in
            self?.relayoutBoardAndEditor()
        }
        boardView.addSubview(editorTextView)
    }

    private func registerDarwinNotifications() {
        notify_register_dispatch("dev.roone.thunk.toggle", &toggleNotifyToken, DispatchQueue.main) { [weak self] _ in
            self?.handleToggleNotification()
        }
        notify_register_dispatch("dev.roone.thunk.capture", &captureNotifyToken, DispatchQueue.main) { [weak self] _ in
            self?.handleCaptureNotification()
        }
        notify_register_dispatch("dev.roone.thunk.show", &showNotifyToken, DispatchQueue.main) { [weak self] _ in
            self?.showPanel(capture: false)
        }
        notify_register_dispatch("dev.roone.thunk.palette", &paletteNotifyToken, DispatchQueue.main) { [weak self] _ in
            self?.handlePaletteNotification()
        }
    }

    // MARK: Show / Hide & Focus Restoration

    func handleToggleNotification() {
        if panel.isVisible {
            hidePanel()
        } else {
            showPanel(capture: false)
        }
    }

    func handleCaptureNotification() {
        showPanel(capture: true)
    }

    func handlePaletteNotification() {
        if panel.isVisible && engine.mode == .command {
            handleBarEscape()
            return
        }
        if !panel.isVisible {
            showPanel(capture: false)
        } else if case .edit(let isNew) = engine.mode {
            _ = engine.commitEdit(text: editorTextView.string, isNew: isNew)
            editorTextView.isHidden = true
            engine.mode = .nav
            saveDocument()
        }
        openBar(for: .command)
    }

    func showPanel(capture: Bool) {
        if !panel.isVisible {
            if let front = NSWorkspace.shared.frontmostApplication,
               front.processIdentifier != ProcessInfo.processInfo.processIdentifier {
                prevApp = front
            }
            if let updated = store.checkExternalChange() {
                applyExternalReload(updated)
            }
        }

        // Position centered on the screen containing the mouse (AeroSpace moves mouse with focus!)
        let mouseLoc = NSEvent.mouseLocation
        let screen = NSScreen.screens.first(where: { NSMouseInRect(mouseLoc, $0.frame, false) })
            ?? NSScreen.main
            ?? NSScreen.screens.first!
        let vf = screen.visibleFrame
        let isPortrait = vf.height > vf.width
        boardView.isPortraitLayout = isPortrait

        let targetW: CGFloat
        let targetH: CGFloat
        if isPortrait {
            targetW = min(floor(vf.width * 0.90), 960)
            targetH = min(floor(vf.height * 0.78), 1480)
        } else {
            targetW = min(floor(vf.width * 0.84), 1760)
            targetH = min(floor(vf.height * 0.66), 780)
        }

        let originX = floor(vf.minX + (vf.width - targetW) / 2)
        let originY = floor(vf.minY + (vf.height - targetH) / 2)
        panel.setFrame(NSRect(x: originX, y: originY, width: targetW, height: targetH), display: true)
        layoutRootSubviews()

        let wasVisible = panel.isVisible
        if !wasVisible {
            panel.alphaValue = 0.0
        }
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        if !wasVisible {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.11
                ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                panel.animator().alphaValue = 1.0
            }
        }

        if capture {
            if case .edit(let isNew) = engine.mode {
                _ = engine.commitEdit(text: editorTextView.string, isNew: isNew)
                editorTextView.isHidden = true
            }
            closeBarIfNeeded()
            _ = engine.insertInboxCapture()
            saveDocument()
            beginEdit(isNew: true, placeCursorAtEnd: true)
        } else {
            panel.makeFirstResponder(boardView)
            relayoutAll()
            boardView.scrollSelectionIntoView()
        }
    }

    func hidePanel() {
        if case .edit(let isNew) = engine.mode {
            _ = engine.commitEdit(text: editorTextView.string, isNew: isNew)
            editorTextView.isHidden = true
            engine.mode = .nav
            saveDocument()
        }
        closeBarIfNeeded()
        store.flushPendingSave(document: engine.document)
        foldStore.setFoldedKeys(engine.foldedKeys, for: engine.document.weekId)

        panel.orderOut(nil)
        if let app = prevApp {
            app.activate(options: [])
            prevApp = nil
        }
    }

    // MARK: Phase Switching (Dusk · Day · Blue hour)

    func cyclePhase() {
        applyPhase(Palette.currentPhase.next, announce: true)
    }

    func applyPhase(_ phase: Phase, announce: Bool) {
        Palette.currentPhase = phase
        foldStore.setPhase(phase)
        panel.appearance = NSAppearance(named: Palette.active.isDark ? .darkAqua : .aqua)
        rootView.layer?.backgroundColor = Palette.canvas.cgColor
        rootView.layer?.borderColor = Palette.strokeSubtle.cgColor
        scrollView.backgroundColor = Palette.canvas
        editorTextView.backgroundColor = Palette.rowEditing
        editorTextView.textColor = Palette.content
        editorTextView.insertionPointColor = Palette.accent
        editorTextView.selectedTextAttributes = [
            .backgroundColor: Palette.accent.withAlphaComponent(0.28),
            .foregroundColor: Palette.content
        ]
        barTextField.textColor = Palette.content
        if let fieldEditor = barTextField.currentEditor() as? NSTextView {
            fieldEditor.insertionPointColor = Palette.accent
            fieldEditor.textColor = Palette.content
        }
        if announce {
            flashStatus("Phase · \(phase.label)")
        }
        relayoutAll()
        barContainerView.needsDisplay = true
    }

    // MARK: Layout Coordination

    private func layoutRootSubviews() {
        let bounds = rootView.bounds
        let topH: CGFloat = 52
        topBarView.frame = NSRect(x: 0, y: bounds.height - topH, width: bounds.width, height: topH)

        var barH: CGFloat = 0
        if !barContainerView.isHidden {
            let suggestionCount = barContainerView.suggestions.count
            barH = 50 + CGFloat(suggestionCount) * 28 + (suggestionCount > 0 ? 10 : 0)
            barContainerView.frame = NSRect(x: 0, y: bounds.height - topH - barH, width: bounds.width, height: barH)
            barTextField.frame = NSRect(x: 48, y: 15, width: max(80, bounds.width - 80), height: 20)
            barContainerView.needsDisplay = true
        }

        scrollView.frame = NSRect(x: 0, y: 0, width: bounds.width, height: max(100, bounds.height - topH - barH))
        boardView.recomputeLayout(viewportSize: scrollView.contentView.bounds.size)
    }

    private func relayoutAll() {
        layoutRootSubviews()
        topBarView.needsDisplay = true
        boardView.needsDisplay = true
    }

    private func relayoutBoardAndEditor() {
        boardView.recomputeLayout(viewportSize: scrollView.contentView.bounds.size)
        positionEditorOverlay()
        boardView.scrollSelectionIntoView()
    }

    private func positionEditorOverlay() {
        guard case .edit = engine.mode,
              let target = boardView.targetRectForSelection(engine.selection) else {
            editorTextView.isHidden = true
            return
        }
        editorTextView.frame = target.textRect
        editorTextView.textContainer?.containerSize = NSSize(width: target.textRect.width, height: 10_000)
        editorTextView.isHidden = false
    }

    // MARK: Persistence & External Reload

    private func saveDocument() {
        store.scheduleSave(engine.document)
    }

    private func saveFolds() {
        foldStore.setFoldedKeys(engine.foldedKeys, for: engine.document.weekId)
    }

    private func handleExternalDiskReload(_ updated: ThunkDocument) {
        if case .edit = engine.mode {
            pendingExternalReload = true
            return
        }
        applyExternalReload(updated)
    }

    private func applyExternalReload(_ updated: ThunkDocument) {
        pendingExternalReload = false
        let oldSel = engine.selection
        engine.document = updated
        engine.selection = oldSel
        engine.clampSelection()
        relayoutAll()
    }

    private func flashStatus(_ msg: String) {
        engine.statusMessage = msg
        topBarView.needsDisplay = true
        statusClearWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.engine.statusMessage = nil
            self?.topBarView.needsDisplay = true
        }
        statusClearWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2, execute: work)
    }

    // MARK: EDIT Mode Transitions

    private func beginEdit(isNew: Bool, placeCursorAtEnd: Bool = true) {
        guard engine.selection.colIndex < engine.document.columns.count else { return }
        let col = engine.document.columns[engine.selection.colIndex]
        let isHeader = (engine.selection.entryIndex == nil)

        // Prevent editing "Inbox" title (column 0 is locked to Inbox)
        if isHeader && engine.selection.colIndex == 0 {
            flashStatus("Inbox title is locked")
            return
        }

        let initialText: String
        if let eIdx = engine.selection.entryIndex,
           eIdx < col.entries.count,
           case .item(let b) = col.entries[eIdx] {
            initialText = b.text
        } else {
            initialText = col.title
        }

        engine.mode = .edit(isNew: isNew)
        editorTextView.isEditingHeader = isHeader

        let para = NSMutableParagraphStyle()
        para.lineHeightMultiple = 1.32
        let font = isHeader ? Typography.columnTitle : Typography.uiRegular
        editorTextView.font = font
        editorTextView.backgroundColor = Palette.rowEditing
        editorTextView.textColor = Palette.content
        editorTextView.insertionPointColor = Palette.accent
        editorTextView.defaultParagraphStyle = para
        editorTextView.typingAttributes = [
            .font: font,
            .foregroundColor: Palette.content,
            .paragraphStyle: para
        ]
        editorTextView.string = initialText
        if placeCursorAtEnd {
            editorTextView.setSelectedRange(NSRange(location: (initialText as NSString).length, length: 0))
        }

        relayoutAll()
        positionEditorOverlay()
        boardView.scrollSelectionIntoView()
        panel.makeFirstResponder(editorTextView)
    }

    private func handleEditorCommitAndExit(_ text: String) {
        guard case .edit(let isNew) = engine.mode else { return }
        let changed = engine.commitEdit(text: text, isNew: isNew)
        engine.mode = .nav
        editorTextView.isHidden = true
        if changed || isNew {
            saveDocument()
        }
        if pendingExternalReload, let updated = store.checkExternalChange() {
            applyExternalReload(updated)
        }
        panel.makeFirstResponder(boardView)
        relayoutAll()
        boardView.scrollSelectionIntoView()
    }

    private func handleEditorCommitAndNext(_ text: String) {
        guard case .edit(let isNew) = engine.mode else { return }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)

        // Pressing Enter on an empty new bullet finishes the list cleanly
        if isNew && trimmed.isEmpty {
            handleEditorCommitAndExit(text)
            return
        }

        _ = engine.commitEdit(text: text, isNew: isNew)
        _ = engine.insertSibling(below: true, initialText: "", pushSnapshot: true)
        saveDocument()
        beginEdit(isNew: true, placeCursorAtEnd: true)
    }

    private func handleEditorIndent(demote: Bool) {
        guard case .edit(let isNew) = engine.mode else { return }
        let currentText = editorTextView.string
        let cursorRange = editorTextView.selectedRange()
        _ = engine.commitEdit(text: currentText, isNew: false)
        let ok = demote ? engine.demoteSubtree() : engine.promoteSubtree()
        if ok {
            saveDocument()
        }
        engine.mode = .edit(isNew: isNew)
        editorTextView.string = currentText
        editorTextView.setSelectedRange(cursorRange)
        relayoutBoardAndEditor()
    }

    private func handleEditorMultilinePaste(lines: [String], prefix: String, suffix: String) {
        engine.splitPasteIntoBullets(lines: lines, currentPrefix: prefix, currentSuffix: suffix)
        saveDocument()
        beginEdit(isNew: false, placeCursorAtEnd: true)
    }

    // MARK: Filter & Command Palette

    private func openBar(for mode: ThunkMode) {
        engine.mode = mode
        barContainerView.isHidden = false
        barContainerView.selectedSuggestionIndex = 0
        if mode == .filter {
            barContainerView.prefixSymbol = "/"
            barContainerView.suggestions = []
            barTextField.stringValue = engine.filterQuery
        } else {
            barContainerView.prefixSymbol = ":"
            barTextField.stringValue = ""
            updateCommandSuggestions(for: "")
        }
        relayoutAll()
        panel.makeFirstResponder(barTextField)
    }

    private func closeBarIfNeeded() {
        if !barContainerView.isHidden {
            barContainerView.isHidden = true
            barContainerView.suggestions = []
            if engine.mode == .filter || engine.mode == .command {
                engine.mode = .nav
            }
        }
    }

    private func handleBarInputChanged(_ text: String) {
        if engine.mode == .filter {
            engine.filterQuery = text
            engine.clampSelection()
            relayoutAll()
        } else if engine.mode == .command {
            updateCommandSuggestions(for: text)
            relayoutAll()
        }
    }

    private func updateCommandSuggestions(for rawInput: String) {
        let q = rawInput.trimmingCharacters(in: .whitespaces).lowercased()

        if q.hasPrefix("phase") || q.hasPrefix("theme") {
            let arg = q.components(separatedBy: .whitespaces).dropFirst().joined(separator: " ")
            let list: [(String, String)] = [
                ("phase dusk", "Warm obsidian dark ground"),
                ("phase day", "Warm parchment light ground"),
                ("phase bluehour", "Deep mineral slate blue")
            ]
            barContainerView.suggestions = arg.isEmpty
                ? list
                : list.filter { $0.0.contains(arg) || $0.1.contains(arg) }
        } else if q.hasPrefix("week") {
            let arg = String(q.dropFirst(4)).trimmingCharacters(in: .whitespaces)
            var list: [(String, String)] = []
            let currentW = WeekHelper.weekId()
            if let prevW = WeekHelper.adjacentWeekId(from: engine.document.weekId, deltaWeeks: -1) {
                list.append(("week \(prevW)", "previous week"))
            }
            if let nextW = WeekHelper.adjacentWeekId(from: engine.document.weekId, deltaWeeks: 1) {
                list.append(("week \(nextW)", "next week"))
            }
            for w in store.listAvailableWeeks() {
                let cmd = "week \(w)"
                if !list.contains(where: { $0.0 == cmd }) {
                    let note = (w == currentW) ? "current week" : (w == engine.document.weekId ? "open" : "existing")
                    list.append((cmd, note))
                }
            }
            if !arg.isEmpty {
                list = list.filter { $0.0.lowercased().contains(arg) }
            }
            barContainerView.suggestions = Array(list.prefix(8))
        } else {
            let base: [(String, String)] = [
                ("phase", "Switch theme phase: Dusk · Day · Blue hour (t)"),
                ("inbox", "New timestamped capture in Inbox (a)"),
                ("new-thread", "Create a new thread column (n)"),
                ("zoom", "Toggle focus zoom on active column (z)"),
                ("undo", "Undo last change (u / ⌘Z)"),
                ("redo", "Redo last change (U / ⌘⇧Z)"),
                ("week", "Switch or list weekly scratch files"),
                ("carry", "Copy unfinished threads from previous week"),
                ("copy-triage", "Copy Claude triage prompt + file path"),
                ("reload", "Reload current file from disk"),
                ("quit", "Quit Thunk daemon")
            ]
            barContainerView.suggestions = q.isEmpty
                ? base
                : base.filter { $0.0.contains(q) || $0.1.contains(q) }
        }
        barContainerView.selectedSuggestionIndex = 0
    }

    private func moveCommandSuggestion(delta: Int) {
        guard engine.mode == .command, !barContainerView.suggestions.isEmpty else { return }
        let count = barContainerView.suggestions.count
        barContainerView.selectedSuggestionIndex = (barContainerView.selectedSuggestionIndex + delta + count) % count
        barContainerView.needsDisplay = true
    }

    private func completeCommandSuggestion() {
        guard engine.mode == .command,
              barContainerView.selectedSuggestionIndex < barContainerView.suggestions.count else { return }
        let picked = barContainerView.suggestions[barContainerView.selectedSuggestionIndex].title
        barTextField.stringValue = picked == "week" ? "week " : picked
        updateCommandSuggestions(for: barTextField.stringValue)
        relayoutAll()
    }

    private func executeSelectedSuggestion() {
        guard barContainerView.selectedSuggestionIndex < barContainerView.suggestions.count else { return }
        let picked = barContainerView.suggestions[barContainerView.selectedSuggestionIndex].title
        if picked == "week" || picked == "phase" {
            barTextField.stringValue = "\(picked) "
            updateCommandSuggestions(for: "\(picked) ")
            relayoutAll()
            return
        }
        executeCommand(picked)
    }

    private func handleBarSubmit(_ text: String) {
        if engine.mode == .filter {
            // Keep filter active and return to NAV so user can act on matches
            closeBarIfNeeded()
            panel.makeFirstResponder(boardView)
            relayoutAll()
            return
        }
        if engine.mode == .command {
            let trimmed = text.trimmingCharacters(in: .whitespaces)
            if trimmed == "week" || trimmed == "phase" {
                barTextField.stringValue = "\(trimmed) "
                updateCommandSuggestions(for: "\(trimmed) ")
                relayoutAll()
                return
            }
            if !barContainerView.suggestions.isEmpty && !trimmed.contains(" ") {
                executeSelectedSuggestion()
                return
            }
            executeCommand(trimmed)
        }
    }

    private func handleBarEscape() {
        if engine.mode == .filter {
            engine.filterQuery = ""
            engine.clampSelection()
        }
        closeBarIfNeeded()
        panel.makeFirstResponder(boardView)
        relayoutAll()
    }

    private func executeCommand(_ raw: String) {
        let parts = raw.trimmingCharacters(in: .whitespaces).components(separatedBy: .whitespaces).filter { !$0.isEmpty }
        guard let cmd = parts.first?.lowercased() else {
            handleBarEscape()
            return
        }

        closeBarIfNeeded()
        panel.makeFirstResponder(boardView)

        switch cmd {
        case "phase", "theme":
            let arg = parts.dropFirst().joined(separator: " ")
            if arg.isEmpty {
                cyclePhase()
                return
            }
            if let nextPhase = Phase.parse(arg) {
                applyPhase(nextPhase, announce: true)
            } else {
                flashStatus("unknown phase: \(arg) (use dusk, day, bluehour)")
                relayoutAll()
            }
            return

        case "inbox":
            _ = engine.insertInboxCapture()
            saveDocument()
            beginEdit(isNew: true, placeCursorAtEnd: true)
            return

        case "new-thread":
            _ = engine.createNewThread()
            saveDocument()
            beginEdit(isNew: true, placeCursorAtEnd: true)
            return

        case "zoom":
            engine.isZoomed.toggle()

        case "undo":
            if engine.undo() {
                saveDocument()
                flashStatus("undo")
            } else {
                flashStatus("nothing to undo")
            }

        case "redo":
            if engine.redo() {
                saveDocument()
                flashStatus("redo")
            } else {
                flashStatus("nothing to redo")
            }

        case "week":
            let arg = parts.dropFirst().first?.lowercased() ?? WeekHelper.weekId()
            let targetWeek: String
            if arg == "prev" {
                targetWeek = WeekHelper.adjacentWeekId(from: engine.document.weekId, deltaWeeks: -1) ?? engine.document.weekId
            } else if arg == "next" {
                targetWeek = WeekHelper.adjacentWeekId(from: engine.document.weekId, deltaWeeks: 1) ?? engine.document.weekId
            } else if arg == "current" || arg == "now" {
                targetWeek = WeekHelper.weekId()
            } else if WeekHelper.isValidWeekId(arg) {
                targetWeek = arg.uppercased()
            } else {
                flashStatus("invalid week: \(arg)")
                relayoutAll()
                return
            }
            saveFolds()
            let loaded = store.switchWeek(to: targetWeek)
            engine = ThunkEngine(document: loaded, foldedKeys: foldStore.foldedKeys(for: loaded.weekId))
            flashStatus("switched to \(loaded.weekId.lowercased())")

        case "carry":
            let prevId = WeekHelper.adjacentWeekId(from: engine.document.weekId, deltaWeeks: -1)
            var sourceDoc: ThunkDocument? = nil
            var sourceName: String = ""
            if let prevId, let doc = store.loadWeek(prevId) {
                sourceDoc = doc
                sourceName = prevId
            } else {
                // Fallback to most recent earlier existing week
                let earlier = store.listAvailableWeeks().first(where: { $0 < engine.document.weekId })
                if let earlier, let doc = store.loadWeek(earlier) {
                    sourceDoc = doc
                    sourceName = earlier
                }
            }
            guard let prev = sourceDoc else {
                flashStatus("no earlier week found")
                relayoutAll()
                return
            }
            let carried = engine.carryUnfinished(from: prev)
            if carried.threads == 0 && carried.inboxItems == 0 {
                flashStatus("nothing new to carry from \(sourceName.lowercased())")
            } else {
                saveDocument()
                flashStatus("carried \(carried.threads)t, \(carried.inboxItems)i from \(sourceName.lowercased())")
            }

        case "copy-triage":
            let path = store.fileURL().path
            let prompt = """
            Review my weekly scratchpad at \(path).
            Each `## <stem> <title>` section is a thread using physical stems (`┆` error, `┃` blocked, `╵` working, `•` done, `◦` idle) and optional triage tags (`→team`, `→keep`, `→drop`).
            1. Group `→team` items into a concise update draft.
            2. Summarize `→keep` / active (`╵`, `┃`, `┆`) threads and propose next steps for next week.
            3. Ignore `→drop` items and highlight anything in `## ◦ inbox` that should be promoted into a thread or dropped.
            """
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(prompt, forType: .string)
            flashStatus("copied claude triage prompt")

        case "reload":
            let doc = store.loadCurrent()
            applyExternalReload(doc)
            flashStatus("reloaded \(doc.weekId.lowercased())")

        case "quit", "q":
            NSApp.terminate(nil)

        default:
            flashStatus("unknown command: \(cmd)")
        }

        relayoutAll()
    }

    // MARK: Mouse Callbacks from BoardView

    func handleRailClick(colIndex: Int) {
        if case .edit(let isNew) = engine.mode {
            _ = engine.commitEdit(text: editorTextView.string, isNew: isNew)
            engine.mode = .nav
            editorTextView.isHidden = true
            saveDocument()
        }
        engine.selection = Selection(colIndex: colIndex, entryIndex: nil)
        engine.clampSelection()
        panel.makeFirstResponder(boardView)
        relayoutAll()
        boardView.scrollSelectionIntoView()
    }

    func handleRowSingleClick(colIndex: Int, entryIndex: Int?) {
        if case .edit(let isNew) = engine.mode {
            _ = engine.commitEdit(text: editorTextView.string, isNew: isNew)
            engine.mode = .nav
            editorTextView.isHidden = true
            saveDocument()
        }
        engine.selection = Selection(colIndex: colIndex, entryIndex: entryIndex)
        panel.makeFirstResponder(boardView)
        relayoutAll()
    }

    func handleRowDoubleClick(colIndex: Int, entryIndex: Int?) {
        handleRowSingleClick(colIndex: colIndex, entryIndex: entryIndex)
        beginEdit(isNew: false, placeCursorAtEnd: true)
    }

    func handleStemClick(colIndex: Int, entryIndex: Int?) {
        handleRowSingleClick(colIndex: colIndex, entryIndex: entryIndex)
        if engine.toggleFold(at: Selection(colIndex: colIndex, entryIndex: entryIndex)) {
            saveFolds()
            relayoutAll()
        }
    }

    func handleColumnBackgroundClick(colIndex: Int) {
        handleRowSingleClick(colIndex: colIndex, entryIndex: nil)
    }

    // MARK: NAV Mode Keymap

    private func clearPendingDelete() {
        engine.pendingDeleteKey = false
        pendingDeleteResetItem?.cancel()
        pendingDeleteResetItem = nil
    }

    func handleNavKeyEvent(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let keyCode = event.keyCode
        let chars = event.charactersIgnoringModifiers ?? ""

        // Ctrl+R redo
        if flags.contains(.control) && chars.lowercased() == "r" {
            clearPendingDelete()
            if engine.redo() {
                saveDocument()
                flashStatus("redo")
                relayoutAll()
                boardView.scrollSelectionIntoView()
            }
            return true
        }

        // Command shortcuts: Cmd+C (yank), Cmd+Z (undo), Cmd+Shift+Z (redo), Cmd+Backspace (delete)
        if flags.contains(.command) {
            if chars.lowercased() == "c" {
                yankFocused()
                return true
            }
            if chars.lowercased() == "z" {
                clearPendingDelete()
                if flags.contains(.shift) {
                    if engine.redo() {
                        saveDocument()
                        flashStatus("redo")
                    }
                } else {
                    if engine.undo() {
                        saveDocument()
                        flashStatus("undo")
                    }
                }
                relayoutAll()
                boardView.scrollSelectionIntoView()
                return true
            }
            if keyCode == 51 || keyCode == 117 {
                if engine.deleteFocused() {
                    saveDocument()
                    if let msg = engine.statusMessage { flashStatus(msg) }
                }
                relayoutAll()
                boardView.scrollSelectionIntoView()
                return true
            }
            return false
        }

        // Option+Shift+P -> command palette (in-app fallback if AeroSpace doesn't catch it)
        if flags.contains(.option) && flags.contains(.shift) && keyCode == 35 {
            openBar(for: .command)
            return true
        }

        // Esc unwind ladder: EDIT -> (handled in editor) -> FILTER/: -> clear active filter -> unzoom -> hide & restore prevApp
        if keyCode == 53 {
            if engine.pendingDeleteKey {
                clearPendingDelete()
                topBarView.needsDisplay = true
                return true
            }
            if !engine.filterQuery.isEmpty {
                engine.filterQuery = ""
                engine.clampSelection()
                relayoutAll()
                return true
            }
            if engine.isZoomed {
                engine.isZoomed = false
                relayoutAll()
                boardView.scrollSelectionIntoView()
                return true
            }
            hidePanel()
            return true
        }

        // Handle pending 'd' for 'dd' delete
        if engine.pendingDeleteKey {
            clearPendingDelete()
            if chars == "d" && !flags.contains(.shift) {
                if engine.deleteFocused() {
                    saveDocument()
                    if let msg = engine.statusMessage { flashStatus(msg) }
                }
                relayoutAll()
                boardView.scrollSelectionIntoView()
                return true
            }
            topBarView.needsDisplay = true
            // Fall through to process this key normally
        }

        // Special keyCodes (arrows, Tab, Space, Return, Backspace/Delete)
        switch keyCode {
        case 123: // Left arrow
            engine.moveColumn(delta: -1)
            relayoutAll(); boardView.scrollSelectionIntoView(); return true
        case 124: // Right arrow
            engine.moveColumn(delta: 1)
            relayoutAll(); boardView.scrollSelectionIntoView(); return true
        case 125: // Down arrow
            engine.moveRow(delta: 1)
            relayoutAll(); boardView.scrollSelectionIntoView(); return true
        case 126: // Up arrow
            engine.moveRow(delta: -1)
            relayoutAll(); boardView.scrollSelectionIntoView(); return true
        case 48, 49: // Tab or Space -> fold/unfold
            if engine.toggleFold() {
                saveFolds()
                relayoutAll()
            }
            return true
        case 36, 76: // Return / Enter -> edit
            beginEdit(isNew: false, placeCursorAtEnd: true)
            return true
        case 51, 117: // Shift+Backspace deletes; plain Backspace is guarded against accidental column wipe
            if flags.contains(.shift) {
                if engine.deleteFocused() {
                    saveDocument()
                    if let msg = engine.statusMessage { flashStatus(msg) }
                }
                relayoutAll(); boardView.scrollSelectionIntoView(); return true
            } else {
                flashStatus("Use ⇧⌫ / ⌘⌫ or dd to delete · u / ⌘Z to undo")
                return true
            }
        default:
            break
        }

        // Character keys
        guard let ch = chars.first else { return false }
        let shifted = flags.contains(.shift)

        switch (ch, shifted) {
        case ("h", false):
            engine.moveColumn(delta: -1)
        case ("l", false):
            engine.moveColumn(delta: 1)
        case ("j", false):
            engine.moveRow(delta: 1)
        case ("k", false):
            engine.moveRow(delta: -1)
        case ("H", _), ("h", true):
            if engine.moveSubtreeHorizontal(delta: -1) { saveDocument() }
        case ("L", _), ("l", true):
            if engine.moveSubtreeHorizontal(delta: 1) { saveDocument() }
        case ("J", _), ("j", true):
            if engine.moveSubtreeVertical(delta: 1) { saveDocument() }
        case ("K", _), ("k", true):
            if engine.moveSubtreeVertical(delta: -1) { saveDocument() }
        case (">", _):
            if engine.demoteSubtree() { saveDocument() }
        case ("<", _):
            if engine.promoteSubtree() { saveDocument() }
        case ("o", false):
            _ = engine.insertSibling(below: true)
            saveDocument()
            beginEdit(isNew: true, placeCursorAtEnd: true)
            return true
        case ("O", _), ("o", true):
            _ = engine.insertSibling(below: false)
            saveDocument()
            beginEdit(isNew: true, placeCursorAtEnd: true)
            return true
        case ("a", false):
            _ = engine.insertInboxCapture()
            saveDocument()
            beginEdit(isNew: true, placeCursorAtEnd: true)
            return true
        case ("i", false):
            beginEdit(isNew: false, placeCursorAtEnd: true)
            return true
        case ("n", false):
            _ = engine.createNewThread()
            saveDocument()
            beginEdit(isNew: true, placeCursorAtEnd: true)
            return true
        case ("s", false):
            if engine.cycleStem(clearItemStem: false) { saveDocument() }
        case ("S", _), ("s", true):
            if engine.cycleStem(clearItemStem: true) { saveDocument() }
        case ("1", false):
            if engine.toggleTriage(.team) { saveDocument() }
        case ("2", false):
            if engine.toggleTriage(.keep) { saveDocument() }
        case ("3", false):
            if engine.toggleTriage(.drop) { saveDocument() }
        case ("d", false):
            engine.pendingDeleteKey = true
            topBarView.needsDisplay = true
            let work = DispatchWorkItem { [weak self] in
                self?.engine.pendingDeleteKey = false
                self?.topBarView.needsDisplay = true
            }
            pendingDeleteResetItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: work)
            return true
        case ("u", false):
            if engine.undo() {
                saveDocument()
                flashStatus("undo")
            }
        case ("U", _), ("u", true):
            if engine.redo() {
                saveDocument()
                flashStatus("redo")
            }
        case ("y", false):
            yankFocused()
            return true
        case ("t", false):
            cyclePhase()
            return true
        case ("z", false):
            engine.isZoomed.toggle()
        case ("/", false):
            openBar(for: .filter)
            return true
        case (":", _):
            openBar(for: .command)
            return true
        default:
            return false
        }

        relayoutAll()
        boardView.scrollSelectionIntoView()
        return true
    }

    private func yankFocused() {
        let (md, label) = engine.focusedMarkdown()
        guard !md.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(md, forType: .string)
        flashStatus(label)
    }
}

// MARK: - Single-Instance Lock & CLI Dispatch

final class InstanceLock {
    private let lockPath: String
    private var fd: Int32 = -1

    init() {
        self.lockPath = "/tmp/thunk-\(getuid()).lock"
    }

    func tryAcquire() -> Bool {
        fd = open(lockPath, O_CREAT | O_RDWR, 0o600)
        guard fd >= 0 else { return false }
        if flock(fd, LOCK_EX | LOCK_NB) != 0 {
            close(fd)
            fd = -1
            return false
        }
        return true
    }

    func isAnotherInstanceRunning() -> Bool {
        let testFD = open(lockPath, O_CREAT | O_RDWR, 0o600)
        guard testFD >= 0 else { return false }
        let locked = (flock(testFD, LOCK_EX | LOCK_NB) != 0)
        if !locked {
            flock(testFD, LOCK_UN)
        }
        close(testFD)
        return locked
    }
}

// MARK: - Self-Test Suite (--self-test, strictly in-memory)

func runSelfTests() -> Int32 {
    var failures: [String] = []
    func check(_ cond: Bool, _ msg: String) {
        if !cond {
            failures.append("FAIL: \(msg)")
        }
    }

    let samplePath = thunkHomeDirectory()
        .appendingPathComponent("notes/scratch/2026-W48.md")
    if let disk = try? String(contentsOf: samplePath, encoding: .utf8) {
        let diskDoc = ThunkDocument.parse(disk, weekId: "2026-W48")
        check(diskDoc.serialize() == disk, "Lossless round-trip mismatch on live file \(samplePath.path)")
        print("[self-test] Lossless round-trip verified on live file: \(samplePath.path) (\(disk.utf8.count) bytes, \(diskDoc.columns.count) threads)")
    }

    let rawContent = """
    # 2026-W48

    ## ◦ inbox
    - 14:15 ask dana about flaky ci on arm64 runner
    - rough idea: let claude triage weekly scratch on friday

    ## ╵ auth retry race →keep
    - jitter missing on 429 backoff path
      - ◦ check nginx proxy_read_timeout
      - ┃ blocked on infra runner image rebuild
    - • ruled out keychain lock on wake

    ## ┃ q1 planning
    - headcount ask for platform team
      - ◦ draft rubric before wednesday sync
    - ┆ confirm budget cutoff date

    ## • fix aerospace snap width →team
    - widened Option-s snap from 2277px to 2577px
    """

    // 1. Lossless byte-for-byte round-trip on fixture
    let doc = ThunkDocument.parse(rawContent, weekId: "2026-W48")
    let serialized = doc.serialize()
    check(serialized == rawContent, "Lossless round-trip mismatch.\nExpected:\n\(rawContent)\nGot:\n\(serialized)")
    check(doc.columns.count >= 4, "Expected >= 4 columns, got \(doc.columns.count)")
    check(doc.columns[0].isInbox, "Column 0 must be inbox")
    check(doc.columns[1].stem == .working && doc.columns[1].triage == .keep, "Column 1 stem/triage parse")
    check(doc.columns[3].stem == .done && doc.columns[3].triage == .team, "Column 3 stem/triage parse")

    // 2. Preserve unknown lines verbatim + auto-insert inbox if missing
    let unknownSample = """
    # 2026-W49
    <!-- custom frontnote -->

    ## alpha thread
    raw paragraph line preserved verbatim
    - first bullet
      - child bullet
    > quoted line
    """
    let parsedUnknown = ThunkDocument.parse(unknownSample, weekId: "2026-W49")
    check(parsedUnknown.columns[0].isInbox, "Missing inbox auto-inserted at col 0")
    check(parsedUnknown.columns[1].stem == .idle, "Missing stem defaults to idle ◦")
    let serUnknown = parsedUnknown.serialize()
    check(serUnknown.contains("<!-- custom frontnote -->"), "Preamble unknown line preserved")
    check(serUnknown.contains("raw paragraph line preserved verbatim"), "Section unknown line preserved")
    check(serUnknown.contains("> quoted line"), "Trailing unknown line preserved")

    // 3. Subtree vertical move (J / K)
    let engine = ThunkEngine(document: doc)
    engine.selection = Selection(colIndex: 1, entryIndex: 0) // "jitter missing..." with 2 children
    check(engine.document.columns[1].descendantCount(at: 0) == 2, "Subtree should have 2 children")
    check(engine.moveSubtreeVertical(delta: 1), "Move subtree down should succeed")
    check(engine.selection.entryIndex == 1, "Moved subtree root should now be at index 1")
    check(engine.document.columns[1].entries[0].item?.text == "ruled out keychain lock on wake", "Previous sibling moved to index 0")
    check(engine.document.columns[1].entries[1].item?.text == "jitter missing on 429 backoff path", "Moved root at index 1")
    check(engine.document.columns[1].entries[2].item?.indent == 1, "Child 1 moved with root")
    check(engine.document.columns[1].entries[3].item?.indent == 1, "Child 2 moved with root")
    check(engine.moveSubtreeVertical(delta: -1), "Move subtree back up should succeed")
    check(engine.selection.entryIndex == 0, "Subtree back at index 0")

    // 4. Demote & Promote (> / <)
    engine.selection = Selection(colIndex: 1, entryIndex: 3) // "ruled out keychain lock on wake" (indent 0)
    check(engine.demoteSubtree(), "Demote should succeed")
    check(engine.document.columns[1].entries[3].item?.indent == 1, "Demoted item has indent 1")
    check(engine.promoteSubtree(), "Promote should succeed")
    check(engine.document.columns[1].entries[3].item?.indent == 0, "Promoted item back to indent 0")

    // 5. Cross-column spatial move (H / L) moves entire subtree and normalizes indent
    engine.selection = Selection(colIndex: 1, entryIndex: 0) // 3-item subtree
    let col2CountBefore = engine.document.columns[2].entries.count
    check(engine.moveSubtreeHorizontal(delta: 1), "Cross-column move right should succeed")
    check(engine.selection.colIndex == 2, "Selection moved to column 2")
    check(engine.document.columns[2].entries.count == col2CountBefore + 3, "All 3 subtree entries moved to col 2")
    check(engine.document.columns[1].entries.count == 1, "Source column has 1 remaining entry")
    // Undo restores exact original document
    check(engine.undo(), "Undo cross-column move")
    check(engine.document.serialize() == rawContent, "Undo restored exact original content")

    // 6. Stem cycling on header and item
    engine.selection = Selection(colIndex: 1, entryIndex: nil)
    check(engine.document.columns[1].stem == .working, "Initial col 1 stem is working")
    _ = engine.cycleStem()
    check(engine.document.columns[1].stem == .blocked, "working -> blocked")
    _ = engine.cycleStem()
    check(engine.document.columns[1].stem == .error, "blocked -> error")
    _ = engine.cycleStem()
    check(engine.document.columns[1].stem == .done, "error -> done")
    _ = engine.cycleStem()
    check(engine.document.columns[1].stem == .idle, "done -> idle")
    _ = engine.cycleStem()
    check(engine.document.columns[1].stem == .working, "idle -> working")

    // 7. Triage tag toggling (1 / 2 / 3)
    check(engine.document.columns[1].triage == .keep, "Initial col 1 triage is →keep")
    _ = engine.toggleTriage(.keep)
    check(engine.document.columns[1].triage == nil, "Toggling active →keep clears it")
    _ = engine.toggleTriage(.team)
    check(engine.document.columns[1].triage == .team, "Toggle →team sets it")
    _ = engine.toggleTriage(.drop)
    check(engine.document.columns[1].triage == .drop, "Toggle →drop switches to →drop")

    // 8. Folding hides descendants and reports hidden count
    engine.selection = Selection(colIndex: 1, entryIndex: 0)
    let visibleBeforeFold = engine.visibleRows(for: 1).count
    check(engine.toggleFold(), "Fold should succeed on parent item")
    let visibleAfterFold = engine.visibleRows(for: 1)
    check(visibleAfterFold.count == visibleBeforeFold - 2, "Folding hid 2 descendants")
    check(visibleAfterFold[1].hiddenDescendantCount == 2, "Fold badge reports 2 hidden descendants")

    // 9. Carry unfinished threads into a fresh week
    let freshNext = ThunkEngine(document: ThunkDocument.empty(weekId: "2026-W49"))
    let carried = freshNext.carryUnfinished(from: doc)
    // Col 1 (working →keep) and Col 2 (blocked) carry; Col 3 (done →team) does not; 2 inbox items carry
    check(carried.threads == 2, "Expected 2 unfinished threads carried, got \(carried.threads)")
    check(carried.inboxItems == 2, "Expected 2 inbox items carried, got \(carried.inboxItems)")

    // 10. TUI / CLI assertions (strictly in-memory)
    failures.append(contentsOf: runTUISelfTests())

    if failures.isEmpty {
        print("[self-test] ALL 10 TEST GROUPS PASSED")
        return 0
    } else {
        for f in failures {
            fputs("\(f)\n", stderr)
        }
        return 1
    }
}

// MARK: - Offscreen Retina Snapshot Renderer (--snapshot <phase> <out.png>)

func renderSnapshot(phaseArg: String, outPath: String) -> Int32 {
    guard let phase = Phase.parse(phaseArg) else {
        fputs("Invalid phase '\(phaseArg)'. Use dusk, day, or bluehour.\n", stderr)
        return 1
    }
    let app = NSApplication.shared
    app.setActivationPolicy(.prohibited)

    Palette.currentPhase = phase

    let demoMarkdown = """
    # 2026-W48

    ## ◦ Inbox
    - 14:12 Ask Dana re: arm64 CI runner flakes
    - 14:38 Dictate rough thoughts on vsock egress proxy
    - ╵ Test Option-Shift-N dictation capture flow

    ## ╵ Swarm Envelope →keep
    - Host daemon owns keys, egress proxy, and WAL
      - ◦ Shared Linux microVM keeps 4–6 workers inside 24 GB
      - ┃ Verify OAuth CLI base-URL override before v0
    - • Banned free-form peer chat; hub-and-spoke only
    - ┆ Check clean-room post-reap test verification
      - ◦ Diff manifest proves zero out-of-lease writes

    ## ┃ Q1 Architecture →team
    - Publish Thunk as standalone native macOS repo
      - • Wire Option-N / Option-Shift-N / Option-Shift-P
      - ◦ Add headless thunk ls --json for agent queries
    - ◦ Narrow capability leases over ~/notes/scratch
    """

    let doc = ThunkDocument.parse(demoMarkdown, weekId: "2026-W48")
    // Fold one child subtree so the folded pill badge is showcased cleanly
    var folded = Set<String>()
    if doc.columns.count > 1, let item = doc.columns[1].entries.last?.item {
        folded.insert(item.foldKey(columnTitle: doc.columns[1].title))
    }
    // Fold "check clean-room..." (index 4 in column 1)
    if doc.columns.count > 1 {
        for entry in doc.columns[1].entries {
            if let b = entry.item, b.text.contains("clean-room") {
                folded.insert(b.foldKey(columnTitle: doc.columns[1].title))
            }
        }
    }

    let controller = ThunkAppController(startAction: nil)
    Palette.currentPhase = phase
    controller.engine = ThunkEngine(document: doc, foldedKeys: folded)
    controller.engine.selection = Selection(colIndex: 1, entryIndex: 0)

    let size = NSSize(width: 1180, height: 610)
    let topH: CGFloat = 52
    let boardH = size.height - topH

    let topBar = ThunkTopBarView(frame: NSRect(x: 0, y: 0, width: size.width, height: topH))
    topBar.controller = controller

    let board = ThunkBoardView(frame: NSRect(x: 0, y: 0, width: size.width, height: boardH))
    board.controller = controller
    board.isPortraitLayout = false
    board.recomputeLayout(viewportSize: NSSize(width: size.width, height: boardH))

    // Render true 2x Retina bitmap directly via CoreGraphics
    let pad: CGFloat = 28
    let canvasSize = NSSize(width: size.width + pad * 2, height: size.height + pad * 2)
    let scale: CGFloat = 2.0
    let pxW = Int(canvasSize.width * scale)
    let pxH = Int(canvasSize.height * scale)

    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pxW,
        pixelsHigh: pxH,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .calibratedRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else {
        fputs("Failed to allocate bitmap\n", stderr)
        return 1
    }
    rep.size = canvasSize

    withExtendedLifetime(controller) {
        NSGraphicsContext.saveGraphicsState()
        if let ctx = NSGraphicsContext(bitmapImageRep: rep) {
            NSGraphicsContext.current = ctx
            ctx.imageInterpolation = .high

            // Outer mineral backdrop slightly stepped from canvas
            let outerBg = phase.isDark ? Palette.wellBg : Palette.surfaceSubtle
            outerBg.setFill()
            NSRect(origin: .zero, size: canvasSize).fill()

            // Drop shadow under 22pt floating sheet
            let sheetRect = NSRect(x: pad, y: pad, width: size.width, height: size.height)
            let sheetPath = NSBezierPath(roundedRect: sheetRect, xRadius: 22, yRadius: 22)
            NSGraphicsContext.saveGraphicsState()
            let shadow = NSShadow()
            shadow.shadowColor = Palette.shadowColor.withAlphaComponent(phase.isDark ? 0.58 : 0.20)
            shadow.shadowBlurRadius = 26
            shadow.shadowOffset = NSSize(width: 0, height: -8)
            shadow.set()
            Palette.canvas.setFill()
            sheetPath.fill()
            NSGraphicsContext.restoreGraphicsState()

            // Clip to rounded floating sheet and draw flipped views in native 2x coordinates
            NSGraphicsContext.saveGraphicsState()
            sheetPath.addClip()

            // Top bar (occupies top 52pt of sheet; flipped NSGraphicsContext so text renders upright!)
            NSGraphicsContext.saveGraphicsState()
            let topCG = ctx.cgContext
            topCG.translateBy(x: pad, y: pad + size.height)
            topCG.scaleBy(x: 1.0, y: -1.0)
            let flippedTopCtx = NSGraphicsContext(cgContext: topCG, flipped: true)
            NSGraphicsContext.current = flippedTopCtx
            topBar.draw(topBar.bounds)
            NSGraphicsContext.restoreGraphicsState()

            // Board (occupies bottom boardH of sheet; flipped NSGraphicsContext)
            NSGraphicsContext.saveGraphicsState()
            let boardCG = ctx.cgContext
            boardCG.translateBy(x: pad, y: pad + boardH)
            boardCG.scaleBy(x: 1.0, y: -1.0)
            let flippedBoardCtx = NSGraphicsContext(cgContext: boardCG, flipped: true)
            NSGraphicsContext.current = flippedBoardCtx
            board.draw(board.bounds)
            NSGraphicsContext.restoreGraphicsState()

            NSGraphicsContext.restoreGraphicsState()

            // Subtle 1pt outer sheet rim
            Palette.strokeSubtle.setStroke()
            sheetPath.lineWidth = 1.0
            sheetPath.stroke()
        }
        NSGraphicsContext.restoreGraphicsState()
    }

    guard let png = rep.representation(using: .png, properties: [:]) else {
        fputs("Failed to encode PNG\n", stderr)
        return 1
    }
    let outURL = URL(fileURLWithPath: outPath)
    try? FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    do {
        try png.write(to: outURL)
        print("[snapshot] wrote \(outPath) (\(pxW)x\(pxH))")
        return 0
    } catch {
        fputs("Failed writing \(outPath): \(error)\n", stderr)
        return 1
    }
}

// MARK: - Entry Point

@main
enum ThunkMain {
    static func main() {
        let args = Array(CommandLine.arguments.dropFirst())

        if args.contains("--self-test") {
            exit(runSelfTests())
        }
        if let snapIdx = args.firstIndex(of: "--snapshot"), snapIdx + 2 < args.count {
            exit(renderSnapshot(phaseArg: args[snapIdx + 1], outPath: args[snapIdx + 2]))
        }
        if args.contains("-h") || args.contains("--help") || args.first == "help" {
            printCLIHelp()
            exit(0)
        }

        // GUI daemon & Darwin notification dispatch
        let daemonActionFlags: Set<String> = ["--toggle", "--capture", "--show", "--palette"]
        if args.contains("--daemon") || args.contains(where: { daemonActionFlags.contains($0) }) {
            let lock = InstanceLock()
            let requestedAction = args.first(where: { daemonActionFlags.contains($0) })

            if let action = requestedAction, lock.isAnotherInstanceRunning() {
                switch action {
                case "--toggle":
                    notify_post("dev.roone.thunk.toggle")
                case "--capture":
                    notify_post("dev.roone.thunk.capture")
                case "--show":
                    notify_post("dev.roone.thunk.show")
                case "--palette":
                    notify_post("dev.roone.thunk.palette")
                default:
                    break
                }
                exit(0)
            }

            if !lock.tryAcquire() {
                exit(0)
            }

            let app = NSApplication.shared
            let controller = ThunkAppController(startAction: requestedAction)
            app.delegate = controller
            app.run()
            exit(0)
        }

        // Terminal / CLI modes (never acquire GUI daemon InstanceLock)
        if let first = args.first {
            let rest = Array(args.dropFirst())
            switch first {
            case "ls":
                exit(runCLIList(rest))
            case "up":
                exit(runCLIUp(rest))
            case "top", "--tui":
                exit(runTUIMain(rest, startInCapture: false))
            case "capture", "-c":
                exit(runTUIMain(rest, startInCapture: true))
            default:
                if first.hasPrefix("--week") || first == "-w" {
                    if isatty(STDOUT_FILENO) != 0 && isatty(STDIN_FILENO) != 0 {
                        exit(runTUIMain(args, startInCapture: false))
                    } else {
                        exit(runCLIList(["--plain"] + args))
                    }
                }
                fputs("thunk: unknown command '\(first)' (run 'thunk --help' for usage)\n", stderr)
                exit(1)
            }
        }

        // No arguments: TTY -> interactive TUI, piped -> ls --plain
        if isatty(STDOUT_FILENO) != 0 && isatty(STDIN_FILENO) != 0 {
            exit(runTUIMain([], startInCapture: false))
        } else {
            exit(runCLIList(["--plain"]))
        }
    }
}
