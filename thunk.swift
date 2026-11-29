import AppKit
import Foundation
import notify

// MARK: - Studio Mineral Dusk Palette & Typography

enum Palette {
    static func hex(_ value: UInt32, alpha: CGFloat = 1.0) -> NSColor {
        let r = CGFloat((value >> 16) & 0xFF) / 255.0
        let g = CGFloat((value >> 8) & 0xFF) / 255.0
        let b = CGFloat(value & 0xFF) / 255.0
        return NSColor(srgbRed: r, green: g, blue: b, alpha: alpha)
    }

    // Ceramic tonal stepping — ZERO 1px card borders, ZERO backdrop-filter, ZERO #000000/#ffffff
    static let canvas        = hex(0x14100e)
    static let surface       = hex(0x181310) // unfocused column
    static let surfaceSubtle = hex(0x1d1714) // header / zoom sibling rail / filter & cmd bar
    static let surfaceRaised = hex(0x231c18) // focused column
    static let rowActive     = hex(0x2a221d) // active row subtle step
    static let rowEditing    = hex(0x2f2620) // active editing well
    static let hoverTint     = hex(0x251e1a)

    static let content       = hex(0xede8df)
    static let contentSec    = hex(0xb9afa2)
    static let meta          = hex(0x988d7f)
    static let accent        = hex(0xd9623b) // 2pt left focus rail

    // Closed 5-state semantic stem colors
    static let stemError     = hex(0xe46b47) // ┆
    static let stemBlocked   = hex(0xe0a238) // ┃
    static let stemWorking   = hex(0x63a3d8) // ╵
    static let stemDone      = hex(0x64ad7e) // •
    static let stemIdle      = hex(0x988d7f) // ◦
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

    static let uiRegular = pickFont(
        names: ["Instrument Sans", "InstrumentSans-Regular", "Inter", "Inter-Regular"],
        size: 13.5,
        fallback: .systemFont(ofSize: 13.5, weight: .regular)
    )
    static let uiMedium = pickFont(
        names: ["Instrument Sans Medium", "InstrumentSans-Medium", "Inter Medium", "Inter-Medium"],
        size: 13.5,
        fallback: .systemFont(ofSize: 13.5, weight: .medium)
    )
    static let columnTitle = pickFont(
        names: ["Instrument Sans SemiBold", "InstrumentSans-SemiBold", "Inter SemiBold", "Inter-SemiBold", "Instrument Sans Medium"],
        size: 14.0,
        fallback: .systemFont(ofSize: 14.0, weight: .semibold)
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
        size: 14.0,
        fallback: .monospacedSystemFont(ofSize: 14.0, weight: .medium)
    )
    static let railLabel = pickFont(
        names: ["Instrument Sans Medium", "InstrumentSans-Medium", "Inter Medium", "Inter-Medium"],
        size: 12.0,
        fallback: .systemFont(ofSize: 12.0, weight: .medium)
    )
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
        color.withAlphaComponent(0.14)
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
            columns: [ThreadColumn(stem: .idle, title: "inbox", triage: nil, entries: [])],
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
            columns.insert(ThreadColumn(stem: .idle, title: "inbox", triage: nil, entries: []), at: 0)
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

final class FoldStore {
    private let stateURL: URL
    private var cache: [String: Set<String>] = [:]

    init() {
        let home = FileManager.default.homeDirectoryForCurrentUser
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

    private func load() {
        guard let data = try? Data(contentsOf: stateURL),
              let dict = try? JSONDecoder().decode([String: [String]].self, from: data) else {
            return
        }
        for (k, v) in dict {
            cache[k] = Set(v)
        }
    }

    private func save() {
        let dir = stateURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let serializable = cache.mapValues { Array($0).sorted() }
        guard let data = try? JSONEncoder().encode(serializable) else { return }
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
        let home = FileManager.default.homeDirectoryForCurrentUser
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
            statusMessage = "deleted '\(shortTitle)' — u / ⌘z undo"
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
                statusMessage = "inbox cannot be deleted"
                return false
            }
            let deletedTitle = document.columns[selection.colIndex].title
            pushUndo()
            document.columns.remove(at: selection.colIndex)
            let shortTitle = deletedTitle.count > 24 ? String(deletedTitle.prefix(24)) + "…" : deletedTitle
            statusMessage = "deleted '\(shortTitle)' — u / ⌘z undo"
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
                    statusMessage = "column 0 stays inbox"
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

    // Layout constants
    private let outerPad: CGFloat = 14
    private let colGap: CGFloat = 12
    private let defaultColWidth: CGFloat = 340
    private let railWidth: CGFloat = 32
    private let railGap: CGFloat = 6
    private let colPadX: CGFloat = 14
    private let colPadY: CGFloat = 12
    private let headerHeight: CGFloat = 34
    private let rowPadY: CGFloat = 5
    private let indentStep: CGFloat = 16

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
        let headerRect = NSRect(x: origin.x + 6, y: y, width: width - 12, height: headerHeight)
        let headerStemRect = NSRect(x: headerRect.minX + 8, y: headerRect.minY, width: 20, height: headerHeight)
        let headerTextRect = NSRect(x: headerStemRect.maxX + 2, y: headerRect.minY + 7, width: headerRect.width - 36, height: 22)
        rowTargets.append(RowHitTarget(rect: headerRect, stemRect: headerStemRect, textRect: headerTextRect, colIndex: colIdx, entryIndex: nil, isHeader: true))
        y += headerHeight + 8

        let editingNow: Bool = {
            if case .edit = engine.mode { return true }
            return false
        }()

        // Item rows
        for row in rows.dropFirst() {
            guard let item = row.item, let eIdx = row.entryIndex else { continue }
            let indentPx = CGFloat(item.indent) * indentStep
            let stemX = origin.x + colPadX + indentPx
            let textX = stemX + 18
            let rightReserve: CGFloat = row.isFolded ? 44 : 12
            let textW = max(80, origin.x + width - textX - rightReserve)

            let isThisEditing = editingNow && engine.selection.colIndex == colIdx && engine.selection.entryIndex == eIdx
            let measureText: String
            if isThisEditing, let editor = controller?.editorTextView {
                measureText = editor.string.isEmpty ? " " : editor.string
            } else {
                measureText = item.text.isEmpty ? " " : item.text
            }

            let textH = measureWrappedHeight(text: measureText, font: Typography.uiRegular, width: textW)
            let rowH = max(26, ceil(textH) + rowPadY * 2)
            let rowRect = NSRect(x: origin.x + 6, y: y, width: width - 12, height: rowH)
            let stemRect = NSRect(x: stemX - 2, y: y, width: 20, height: rowH)
            let textRect = NSRect(x: textX, y: y + rowPadY, width: textW, height: max(18, ceil(textH) + 2))

            rowTargets.append(RowHitTarget(rect: rowRect, stemRect: stemRect, textRect: textRect, colIndex: colIdx, entryIndex: eIdx, isHeader: false))
            y += rowH + 2
        }

        y += colPadY
        return max(minHeight, y - origin.y)
    }

    private func measureWrappedHeight(text: String, font: NSFont, width: CGFloat) -> CGFloat {
        let para = NSMutableParagraphStyle()
        para.lineHeightMultiple = 1.22
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .paragraphStyle: para]
        let rect = (text as NSString).boundingRect(
            with: NSSize(width: width, height: 10_000),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: attrs
        )
        // Account for trailing newline in editor
        let extraLine: CGFloat = text.hasSuffix("\n") ? (font.ascender - font.descender + 4) : 0
        return max(18, rect.height + extraLine)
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

    // MARK: Drawing (Studio Mineral Dusk Ceramic Tonal Stepping)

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
            let pt = NSPoint(x: (bounds.width - size.width) / 2, y: 64)
            (msg as NSString).draw(at: pt, withAttributes: attrs)
            return
        }

        // Draw zoom sibling rails
        for rail in railTargets {
            drawSiblingRail(rail, engine: engine)
        }

        // Draw columns (tonal stepping, zero borders!)
        for colInfo in columnRects {
            let bg = colInfo.isFocused ? Palette.surfaceRaised : Palette.surface
            let path = NSBezierPath(roundedRect: colInfo.rect, xRadius: 8, yRadius: 8)
            bg.setFill()
            path.fill()

            // Crisp 2pt terracotta accent rail on focused column
            if colInfo.isFocused {
                NSGraphicsContext.saveGraphicsState()
                path.addClip()
                Palette.accent.setFill()
                NSRect(x: colInfo.rect.minX, y: colInfo.rect.minY, width: 2.0, height: colInfo.rect.height).fill()
                NSGraphicsContext.restoreGraphicsState()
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

            if isSelected {
                let rowBg = isEditingThis ? Palette.rowEditing : Palette.rowActive
                let rowPath = NSBezierPath(roundedRect: target.rect, xRadius: 5, yRadius: 5)
                rowBg.setFill()
                rowPath.fill()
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
        let path = NSBezierPath(roundedRect: rail.rect, xRadius: 6, yRadius: 6)
        Palette.surfaceSubtle.setFill()
        path.fill()

        if isPortraitLayout {
            // Compact horizontal strip
            let stemAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoStem,
                .foregroundColor: col.stem.color
            ]
            (col.stem.rawValue as NSString).draw(at: NSPoint(x: rail.rect.minX + 10, y: rail.rect.minY + 5), withAttributes: stemAttrs)
            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.railLabel,
                .foregroundColor: Palette.meta
            ]
            (col.title as NSString).draw(at: NSPoint(x: rail.rect.minX + 28, y: rail.rect.minY + 6), withAttributes: titleAttrs)
            return
        }

        // Stem glyph centered at top
        let stemAttrs: [NSAttributedString.Key: Any] = [
            .font: Typography.monoStem,
            .foregroundColor: col.stem.color
        ]
        let stemStr = col.stem.rawValue as NSString
        let stemSize = stemStr.size(withAttributes: stemAttrs)
        stemStr.draw(at: NSPoint(x: rail.rect.midX - stemSize.width / 2, y: rail.rect.minY + 12), withAttributes: stemAttrs)

        // Rotated column title (vertical rail)
        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: Typography.railLabel,
            .foregroundColor: Palette.meta
        ]
        let titleText = (col.title.isEmpty ? "untitled" : col.title) as NSString
        let maxTextW = max(40, rail.rect.height - 64)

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
                .font: Typography.monoSmall,
                .foregroundColor: Palette.meta.withAlphaComponent(0.75)
            ]
            let sz = countStr.size(withAttributes: countAttrs)
            countStr.draw(at: NSPoint(x: rail.rect.midX - sz.width / 2, y: rail.rect.maxY - sz.height - 10), withAttributes: countAttrs)
        }
    }

    private func drawColumnHeader(col: ThreadColumn, target: RowHitTarget, isFocusedCol: Bool, isEditing: Bool) {
        // Stem glyph
        let stemAttrs: [NSAttributedString.Key: Any] = [
            .font: Typography.monoStem,
            .foregroundColor: col.stem.color
        ]
        (col.stem.rawValue as NSString).draw(at: NSPoint(x: target.stemRect.minX, y: target.rect.minY + 8), withAttributes: stemAttrs)

        // Optional triage pill on right
        var tagWidth: CGFloat = 0
        if let tag = col.triage {
            let tagAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoSmall,
                .foregroundColor: tag.color
            ]
            let tagStr = tag.rawValue as NSString
            let sz = tagStr.size(withAttributes: tagAttrs)
            let pillW = sz.width + 12
            let pillH = sz.height + 4
            let pillRect = NSRect(
                x: target.rect.maxX - pillW - 8,
                y: target.rect.midY - pillH / 2,
                width: pillW,
                height: pillH
            )
            let pillPath = NSBezierPath(roundedRect: pillRect, xRadius: 4, yRadius: 4)
            tag.pillBackground.setFill()
            pillPath.fill()
            tagStr.draw(at: NSPoint(x: pillRect.minX + 6, y: pillRect.minY + 2), withAttributes: tagAttrs)
            tagWidth = pillW + 12
        }

        if !isEditing {
            let titleColor = isFocusedCol ? Palette.content : Palette.contentSec
            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.columnTitle,
                .foregroundColor: titleColor
            ]
            let titleRect = NSRect(
                x: target.textRect.minX,
                y: target.rect.minY + 8,
                width: max(40, target.rect.maxX - target.textRect.minX - tagWidth - 8),
                height: 20
            )
            let displayTitle = col.title.isEmpty ? "untitled" : col.title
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
        // Stem / bullet glyph (or fold chevron indicator)
        let glyph: String
        let glyphColor: NSColor
        if let stem = bullet.stem {
            glyph = stem.rawValue
            glyphColor = stem.color
        } else if hasChildren {
            glyph = isFolded ? "▸" : "▾"
            glyphColor = Palette.meta
        } else {
            glyph = "·"
            glyphColor = Palette.meta.withAlphaComponent(0.75)
        }

        let glyphAttrs: [NSAttributedString.Key: Any] = [
            .font: Typography.monoStem,
            .foregroundColor: glyphColor
        ]
        (glyph as NSString).draw(at: NSPoint(x: target.stemRect.minX + 2, y: target.rect.minY + rowPadY - 1), withAttributes: glyphAttrs)

        // Subtle vertical hierarchy guide for indented items
        if bullet.indent > 0 {
            let guideX = target.stemRect.minX - indentStep + 7
            Palette.meta.withAlphaComponent(0.14).setFill()
            NSRect(x: guideX, y: target.rect.minY, width: 1, height: target.rect.height).fill()
        }

        // Item text (hidden while inline NSTextView overlay covers it)
        if !isEditing {
            let para = NSMutableParagraphStyle()
            para.lineHeightMultiple = 1.22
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
                attrs[.strikethroughColor] = Palette.meta.withAlphaComponent(0.5)
            }
            (bullet.text as NSString).draw(
                with: target.textRect,
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: attrs
            )
        }

        // Folded child count badge: "▸ N"
        if isFolded && hiddenCount > 0 {
            let badgeText = "▸ \(hiddenCount)" as NSString
            let badgeAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoSmall,
                .foregroundColor: Palette.meta
            ]
            let sz = badgeText.size(withAttributes: badgeAttrs)
            let pillRect = NSRect(
                x: target.rect.maxX - sz.width - 14,
                y: target.rect.minY + rowPadY,
                width: sz.width + 10,
                height: sz.height + 2
            )
            let pillPath = NSBezierPath(roundedRect: pillRect, xRadius: 4, yRadius: 4)
            Palette.surfaceSubtle.setFill()
            pillPath.fill()
            badgeText.draw(at: NSPoint(x: pillRect.minX + 5, y: pillRect.minY + 1), withAttributes: badgeAttrs)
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

    override func draw(_ dirtyRect: NSRect) {
        Palette.surfaceSubtle.setFill()
        dirtyRect.fill()

        guard let controller else { return }
        let engine = controller.engine

        // Left: lowercase chrome — "thunk · 2026-w48 · N threads"
        let threadCount = engine.document.columns.count
        let weekLower = engine.document.weekId.lowercased()
        let leftText = bounds.width < 560
            ? "thunk · \(weekLower) · \(threadCount)t"
            : "thunk · \(weekLower) · \(threadCount) \(threadCount == 1 ? "thread" : "threads")"
        let leftAttrs: [NSAttributedString.Key: Any] = [
            .font: Typography.monoMedium,
            .foregroundColor: Palette.contentSec
        ]
        let leftStr = leftText as NSString
        let leftSize = leftStr.size(withAttributes: leftAttrs)
        let leftY = floor((bounds.height - leftSize.height) / 2)
        leftStr.draw(at: NSPoint(x: 16, y: leftY), withAttributes: leftAttrs)

        // Right: mode pill + responsive concise hint (never overlaps left badges)
        let modeLabel: String
        let modeColor: NSColor
        switch engine.mode {
        case .nav:
            if engine.pendingDeleteKey {
                modeLabel = "d…"
                modeColor = Palette.stemError
            } else {
                modeLabel = "nav"
                modeColor = Palette.accent
            }
        case .edit:
            modeLabel = "edit"
            modeColor = Palette.stemWorking
        case .filter:
            modeLabel = "/ filter"
            modeColor = Palette.stemBlocked
        case .command:
            modeLabel = ": cmd"
            modeColor = Palette.stemDone
        }

        let modeAttrs: [NSAttributedString.Key: Any] = [
            .font: Typography.monoSmall,
            .foregroundColor: modeColor
        ]
        let modeStr = modeLabel as NSString
        let modeSize = modeStr.size(withAttributes: modeAttrs)

        let pillW = modeSize.width + 14
        let pillH: CGFloat = 20
        let pillRect = NSRect(x: bounds.width - pillW - 14, y: floor((bounds.height - pillH) / 2), width: pillW, height: pillH)
        let pillPath = NSBezierPath(roundedRect: pillRect, xRadius: 4, yRadius: 4)
        modeColor.withAlphaComponent(0.14).setFill()
        pillPath.fill()
        modeStr.draw(at: NSPoint(x: pillRect.minX + 7, y: pillRect.minY + floor((pillH - modeSize.height) / 2)), withAttributes: modeAttrs)

        let hints: String
        switch engine.mode {
        case .nav:
            if bounds.width >= 960 {
                hints = "hjkl nav · HJKL move · ⌥⇧p palette · u undo · esc"
            } else if bounds.width >= 620 {
                hints = "⌥⇧p palette · / filter · esc"
            } else {
                hints = "⌥⇧p palette"
            }
        case .edit:
            hints = bounds.width >= 760
                ? "enter next · ⇧enter newline · tab indent · esc done"
                : "enter next · esc done"
        case .filter:
            hints = "enter keep · esc clear"
        case .command:
            hints = "↑↓ pick · enter run · esc close"
        }

        let hintAttrs: [NSAttributedString.Key: Any] = [
            .font: Typography.monoSmall,
            .foregroundColor: Palette.meta
        ]
        let hintStr = hints as NSString
        let hintSize = hintStr.size(withAttributes: hintAttrs)
        let hintY = floor((bounds.height - hintSize.height) / 2)

        // Optional transient status / filter / zoom badges (clipped before right hint)
        var statusX = 16 + leftSize.width + 14
        let rightLimit = pillRect.minX - 14
        let hintX = pillRect.minX - hintSize.width - 14
        let showHint = (engine.statusMessage == nil) && (hintX > statusX + 20)
        let badgeLimit = showHint ? (hintX - 14) : rightLimit

        if !engine.filterQuery.isEmpty && engine.mode == .nav {
            let fBadge = "/ \(engine.filterQuery)" as NSString
            let fAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoSmall,
                .foregroundColor: Palette.accent
            ]
            let fSize = fBadge.size(withAttributes: fAttrs)
            if statusX + fSize.width <= badgeLimit {
                fBadge.draw(at: NSPoint(x: statusX, y: floor((bounds.height - fSize.height) / 2)), withAttributes: fAttrs)
                statusX += fSize.width + 12
            }
        }
        if engine.isZoomed {
            let zBadge = "zoom" as NSString
            let zAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoSmall,
                .foregroundColor: Palette.stemWorking
            ]
            let zSize = zBadge.size(withAttributes: zAttrs)
            if statusX + zSize.width <= badgeLimit {
                zBadge.draw(at: NSPoint(x: statusX, y: floor((bounds.height - zSize.height) / 2)), withAttributes: zAttrs)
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
            let mRect = NSRect(x: statusX, y: floor((bounds.height - mSize.height) / 2), width: badgeLimit - statusX, height: mSize.height + 2)
            (msg as NSString).draw(in: mRect, withAttributes: mAttrs)
        }

        if showHint {
            hintStr.draw(at: NSPoint(x: hintX, y: hintY), withAttributes: hintAttrs)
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
        Palette.surfaceSubtle.setFill()
        dirtyRect.fill()

        // Prefix symbol ("/" or ":")
        let prefixAttrs: [NSAttributedString.Key: Any] = [
            .font: Typography.monoMedium,
            .foregroundColor: Palette.accent
        ]
        (prefixSymbol as NSString).draw(at: NSPoint(x: 16, y: 9), withAttributes: prefixAttrs)

        // Suggestions list below input row
        var y: CGFloat = 34
        for (idx, item) in suggestions.enumerated() {
            let rowRect = NSRect(x: 10, y: y, width: bounds.width - 20, height: 24)
            if idx == selectedSuggestionIndex {
                let p = NSBezierPath(roundedRect: rowRect, xRadius: 4, yRadius: 4)
                Palette.surfaceRaised.setFill()
                p.fill()
            }
            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoMedium,
                .foregroundColor: idx == selectedSuggestionIndex ? Palette.content : Palette.contentSec
            ]
            (item.title as NSString).draw(at: NSPoint(x: 24, y: y + 4), withAttributes: titleAttrs)

            let detailAttrs: [NSAttributedString.Key: Any] = [
                .font: Typography.monoSmall,
                .foregroundColor: Palette.meta
            ]
            (item.detail as NSString).draw(at: NSPoint(x: 180, y: y + 5), withAttributes: detailAttrs)
            y += 24
        }
    }

    override func mouseDown(with event: NSEvent) {
        let pt = convert(event.locationInWindow, from: nil)
        guard pt.y >= 34 else { return }
        let idx = Int((pt.y - 34) / 24)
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
        rootView.layer?.cornerRadius = 10
        rootView.layer?.masksToBounds = true
        panel.contentView = rootView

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

        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)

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

    // MARK: Layout Coordination

    private func layoutRootSubviews() {
        let bounds = rootView.bounds
        let topH: CGFloat = 38
        topBarView.frame = NSRect(x: 0, y: bounds.height - topH, width: bounds.width, height: topH)

        var barH: CGFloat = 0
        if !barContainerView.isHidden {
            let suggestionCount = barContainerView.suggestions.count
            barH = 34 + CGFloat(suggestionCount) * 24 + (suggestionCount > 0 ? 6 : 0)
            barContainerView.frame = NSRect(x: 0, y: bounds.height - topH - barH, width: bounds.width, height: barH)
            barTextField.frame = NSRect(x: 34, y: 8, width: bounds.width - 48, height: 20)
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

        // Prevent editing "inbox" title (column 0 is locked to inbox)
        if isHeader && engine.selection.colIndex == 0 {
            flashStatus("inbox title is locked")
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
        para.lineHeightMultiple = 1.22
        let font = isHeader ? Typography.columnTitle : Typography.uiRegular
        editorTextView.font = font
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

        if q.hasPrefix("week") {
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
                ("inbox", "new timestamped capture in inbox (a)"),
                ("new-thread", "create a new thread column (n)"),
                ("zoom", "toggle focus zoom on active column (z)"),
                ("undo", "undo last change (u / ⌘z)"),
                ("redo", "redo last change (U / ⌘⇧z)"),
                ("week", "switch or list weekly scratch files"),
                ("carry", "copy unfinished threads from previous week"),
                ("copy-triage", "copy claude triage prompt + file path"),
                ("reload", "reload current file from disk"),
                ("quit", "quit thunk daemon")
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
        if picked == "week" {
            barTextField.stringValue = "week "
            updateCommandSuggestions(for: "week ")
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
            if trimmed == "week" {
                barTextField.stringValue = "week "
                updateCommandSuggestions(for: "week ")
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
                flashStatus("use ⇧⌫ / ⌘⌫ or dd to delete · u / ⌘z undo")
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

    let samplePath = FileManager.default.homeDirectoryForCurrentUser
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

    if failures.isEmpty {
        print("[self-test] ALL 9 TEST GROUPS PASSED")
        return 0
    } else {
        for f in failures {
            fputs("\(f)\n", stderr)
        }
        return 1
    }
}

// MARK: - Entry Point

let args = CommandLine.arguments
if args.contains("--self-test") {
    exit(runSelfTests())
}

let lock = InstanceLock()
let requestedAction = args.first(where: { $0 == "--toggle" || $0 == "--capture" || $0 == "--show" || $0 == "--palette" })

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
    // Another daemon is already running and no action flag was passed
    exit(0)
}

let app = NSApplication.shared
let controller = ThunkAppController(startAction: requestedAction)
app.delegate = controller
app.run()
