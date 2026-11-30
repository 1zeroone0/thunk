import Darwin
import Foundation

// MARK: - Host-Respecting ANSI-16 Palette & Escapes (Delegated to tokens.swift / TUIGrammar)

enum ANSI {
    static let reset       = TUIGrammar.reset
    static let bold        = TUIGrammar.bold
    static let dim         = TUIGrammar.dim
    static let underline   = TUIGrammar.underline
    static let activeTab   = TUIGrammar.activeTab
    static let reverse     = TUIGrammar.reverse
    static let accent      = TUIGrammar.accent

    // Standard ANSI-16 semantic foregrounds from StatusSignal (spec/tui-grammar.md)
    static let red         = StatusSignal.error.ansiForegroundSGR
    static let green       = StatusSignal.done.ansiForegroundSGR
    static let yellow      = StatusSignal.blocked(nil).ansiForegroundSGR
    static let blue        = StatusSignal.working.ansiForegroundSGR
    static let brightBlack = StatusSignal.idle.ansiForegroundSGR

    // Screen / cursor / input mode controls
    static let clearScreen  = "\u{1B}[2J\u{1B}[H"
    static let clearEOL     = "\u{1B}[K"
    static let hideCursor   = "\u{1B}[?25l"
    static let showCursor   = "\u{1B}[?25h"
    static let enterAlt     = "\u{1B}[?1049h"
    static let exitAlt      = "\u{1B}[?1049l"
    static let enablePaste  = "\u{1B}[?2004h"
    static let disablePaste = "\u{1B}[?2004l"

    static func moveTo(row: Int, col: Int) -> String {
        "\u{1B}[\(max(1, row));\(max(1, col))H"
    }

    static var colorDisabled: Bool {
        if let noColor = ProcessInfo.processInfo.environment["NO_COLOR"], !noColor.isEmpty {
            return true
        }
        return false
    }
}

extension Stem {
    var stateName: String { signal.key }
    var ansiColor: String { signal.ansiForegroundSGR }
    var ansiSelected: String { signal.ansiSelectedSGR }

    static func parseStateName(_ raw: String) -> Stem? {
        switch raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "error", "err", "┆":       return .error
        case "blocked", "block", "┃":   return .blocked
        case "working", "work", "╵":    return .working
        case "done", "ok", "•":         return .done
        case "idle", "◦":               return .idle
        default:                        return nil
        }
    }
}

extension TriageTag {
    var shortName: String {
        switch self {
        case .team: return "team"
        case .keep: return "keep"
        case .drop: return "drop"
        }
    }

    var ansiColor: String {
        switch self {
        case .team: return ANSI.blue
        case .keep: return ANSI.green
        case .drop: return ANSI.red
        }
    }

    static func parseName(_ raw: String) -> TriageTag? {
        let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "→", with: "")
        switch cleaned {
        case "team": return .team
        case "keep": return .keep
        case "drop": return .drop
        default:     return nil
        }
    }
}

// MARK: - UTF-8 Display Width & Word Wrapping

enum DisplayWidth {
    static func scalarWidth(_ scalar: Unicode.Scalar) -> Int {
        let v = scalar.value
        if v == 0 || v < 0x20 || (v >= 0x7F && v < 0xA0) { return 0 }
        if v < 0x7F { return 1 }

        // Combining marks, variation selectors, zero-width joiners
        if (v >= 0x0300 && v <= 0x036F) ||
           (v >= 0x1AB0 && v <= 0x1AFF) ||
           (v >= 0x1DC0 && v <= 0x1DFF) ||
           (v >= 0x200B && v <= 0x200F) ||
           (v >= 0x202A && v <= 0x202E) ||
           (v >= 0x20D0 && v <= 0x20FF) ||
           (v >= 0xFE00 && v <= 0xFE0F) ||
           (v >= 0xFE20 && v <= 0xFE2F) ||
           v == 0xFEFF ||
           (v >= 0xE0100 && v <= 0xE01EF) {
            return 0
        }

        // Box drawing, arrows, punctuation, geometric UI glyphs (stems ┆┃╵•◦, →, ▸, ─, │, ·, …)
        if (v >= 0x2000 && v <= 0x206F) ||
           (v >= 0x2190 && v <= 0x21FF) ||
           (v >= 0x2500 && v <= 0x25FF) {
            return 1
        }

        // Wide East Asian & Emoji blocks
        if (v >= 0x1100 && v <= 0x115F) ||
           v == 0x2329 || v == 0x232A ||
           (v >= 0x2E80 && v <= 0x303E) ||
           (v >= 0x3040 && v <= 0xA4CF) ||
           (v >= 0xAC00 && v <= 0xD7A3) ||
           (v >= 0xF900 && v <= 0xFAFF) ||
           (v >= 0xFE10 && v <= 0xFE19) ||
           (v >= 0xFE30 && v <= 0xFE6F) ||
           (v >= 0xFF00 && v <= 0xFF60) ||
           (v >= 0xFFE0 && v <= 0xFFE6) ||
           (v >= 0x1F300 && v <= 0x1FAFF) ||
           (v >= 0x20000 && v <= 0x3FFFD) {
            return 2
        }

        return 1
    }

    static func charWidth(_ ch: Character) -> Int {
        if ch == "\n" || ch == "\r" { return 0 }
        if ch == "\t" { return 2 }
        let scalars = ch.unicodeScalars
        if scalars.contains(where: { $0.value == 0xFE0F || $0.value == 0x200D }) {
            return 2
        }
        var total = 0
        for s in scalars {
            let w = scalarWidth(s)
            if w == 2 { return 2 }
            total = max(total, w)
        }
        return total
    }

    static func width(of text: String) -> Int {
        var total = 0
        for ch in text {
            total += charWidth(ch)
        }
        return total
    }

    static func truncate(_ text: String, maxWidth: Int, ellipsis: String = "…") -> String {
        guard maxWidth > 0 else { return "" }
        if width(of: text) <= maxWidth { return text }
        let ellW = width(of: ellipsis)
        if maxWidth <= ellW {
            var out = ""
            var used = 0
            for ch in text {
                let w = charWidth(ch)
                if used + w > maxWidth { break }
                out.append(ch)
                used += w
            }
            return out
        }
        let budget = maxWidth - ellW
        var out = ""
        var used = 0
        for ch in text {
            let w = charWidth(ch)
            if used + w > budget { break }
            out.append(ch)
            used += w
        }
        return out + ellipsis
    }

    static func padRight(_ text: String, to width: Int) -> String {
        let w = self.width(of: text)
        if w >= width { return text }
        return text + String(repeating: " ", count: width - w)
    }

    struct WrappedSegment {
        let text: String
        let startCharIndex: Int
        let endCharIndex: Int // exclusive
        let width: Int
    }

    /// Word-wraps `chars` at display width `maxWidth`, tracking exact grapheme indices for cursor mapping.
    static func wrapChars(_ chars: [Character], maxWidth: Int) -> [WrappedSegment] {
        let limit = max(1, maxWidth)
        if chars.isEmpty {
            return [WrappedSegment(text: "", startCharIndex: 0, endCharIndex: 0, width: 0)]
        }

        var segments: [WrappedSegment] = []
        var lineStart = 0
        var i = 0
        var lineWidth = 0
        var lastBreakAfterSpace: Int? = nil

        while i < chars.count {
            let ch = chars[i]
            if ch == "\n" {
                let slice = String(chars[lineStart..<i])
                segments.append(WrappedSegment(text: slice, startCharIndex: lineStart, endCharIndex: i, width: lineWidth))
                i += 1
                lineStart = i
                lineWidth = 0
                lastBreakAfterSpace = nil
                continue
            }

            let w = charWidth(ch)
            if lineWidth + w > limit && i > lineStart {
                if let brk = lastBreakAfterSpace, brk > lineStart {
                    // Trim trailing spaces at wrap point visually while preserving char index mapping
                    var visualEnd = brk
                    while visualEnd > lineStart && chars[visualEnd - 1] == " " {
                        visualEnd -= 1
                    }
                    let slice = String(chars[lineStart..<visualEnd])
                    segments.append(WrappedSegment(
                        text: slice,
                        startCharIndex: lineStart,
                        endCharIndex: brk,
                        width: width(of: slice)
                    ))
                    lineStart = brk
                    i = brk
                    lineWidth = 0
                    lastBreakAfterSpace = nil
                    continue
                } else {
                    let slice = String(chars[lineStart..<i])
                    segments.append(WrappedSegment(text: slice, startCharIndex: lineStart, endCharIndex: i, width: lineWidth))
                    lineStart = i
                    lineWidth = 0
                    lastBreakAfterSpace = nil
                    continue
                }
            }

            lineWidth += w
            i += 1
            if ch == " " {
                lastBreakAfterSpace = i
            }
        }

        if lineStart <= chars.count {
            let slice = String(chars[lineStart..<chars.count])
            segments.append(WrappedSegment(text: slice, startCharIndex: lineStart, endCharIndex: chars.count, width: lineWidth))
        }

        return segments
    }

    static func wrap(_ text: String, maxWidth: Int) -> [WrappedSegment] {
        wrapChars(Array(text), maxWidth: maxWidth)
    }

    static func visibleWidthStrippingANSI(_ styled: String) -> Int {
        var w = 0
        var inEsc = false
        for ch in styled {
            if inEsc {
                if ch.isASCII, let v = ch.asciiValue, (0x40...0x7E).contains(v) {
                    inEsc = false
                }
                continue
            }
            if ch == "\u{1B}" {
                inEsc = true
                continue
            }
            w += charWidth(ch)
        }
        return w
    }
}

// MARK: - POSIX Signal-Safe Terminal Lifecycle

private var gOrigTermios = termios()
private var gTermRawActive: sig_atomic_t = 0
private var gWinchFlag: sig_atomic_t = 0
private var gTerminateFlag: sig_atomic_t = 0

private let gRestoreSequenceBytes: [UInt8] = Array(
    (ANSI.reset + ANSI.disablePaste + ANSI.showCursor + ANSI.exitAlt).utf8
)

private func writeAllFD(_ fd: Int32, bytes: UnsafePointer<UInt8>, count: Int) {
    var written = 0
    while written < count {
        let n = Darwin.write(fd, bytes.advanced(by: written), count - written)
        if n > 0 {
            written += n
        } else if n < 0 && errno == EINTR {
            continue
        } else {
            break
        }
    }
}

private func writeStringFD(_ fd: Int32, _ str: String) {
    let bytes = Array(str.utf8)
    bytes.withUnsafeBufferPointer { buf in
        guard let base = buf.baseAddress else { return }
        writeAllFD(fd, bytes: base, count: buf.count)
    }
}

private func restoreTerminalSignalSafe() {
    if gTermRawActive != 0 {
        gTermRawActive = 0
        var orig = gOrigTermios
        _ = tcsetattr(STDIN_FILENO, TCSAFLUSH, &orig)
        gRestoreSequenceBytes.withUnsafeBufferPointer { buf in
            if let base = buf.baseAddress {
                writeAllFD(STDOUT_FILENO, bytes: base, count: buf.count)
            }
        }
    }
}

private func handleWinchSignal(_ sig: Int32) {
    gWinchFlag = 1
}

private func handleTerminateSignal(_ sig: Int32) {
    // Flag-only so in-flight frames never corrupt the main screen; run() commits draft & restores cleanly.
    gTerminateFlag = sig
}

private func handleAtExit() {
    restoreTerminalSignalSafe()
}

final class TerminalSession {
    private var active = false

    static func size() -> (cols: Int, rows: Int) {
        var ws = winsize()
        if ioctl(STDOUT_FILENO, TIOCGWINSZ, &ws) == 0, ws.ws_col > 0, ws.ws_row > 0 {
            return (Int(ws.ws_col), Int(ws.ws_row))
        }
        let env = ProcessInfo.processInfo.environment
        if let c = env["COLUMNS"].flatMap(Int.init), let r = env["LINES"].flatMap(Int.init), c > 0, r > 0 {
            return (c, r)
        }
        return (80, 24)
    }

    func enter() -> Bool {
        guard isatty(STDIN_FILENO) != 0, isatty(STDOUT_FILENO) != 0 else { return false }
        guard tcgetattr(STDIN_FILENO, &gOrigTermios) == 0 else { return false }

        var raw = gOrigTermios
        cfmakeraw(&raw)
        withUnsafeMutableBytes(of: &raw.c_cc) { ptr in
            ptr[Int(VMIN)] = 0
            ptr[Int(VTIME)] = 0
        }
        guard tcsetattr(STDIN_FILENO, TCSAFLUSH, &raw) == 0 else { return false }

        gTermRawActive = 1
        gWinchFlag = 0
        gTerminateFlag = 0
        active = true

        atexit(handleAtExit)

        var winchAction = sigaction()
        winchAction.__sigaction_u.__sa_handler = handleWinchSignal
        sigemptyset(&winchAction.sa_mask)
        winchAction.sa_flags = 0 // Do not set SA_RESTART so poll() wakes on resize
        sigaction(SIGWINCH, &winchAction, nil)

        var termAction = sigaction()
        termAction.__sigaction_u.__sa_handler = handleTerminateSignal
        sigemptyset(&termAction.sa_mask)
        termAction.sa_flags = 0
        sigaction(SIGINT, &termAction, nil)
        sigaction(SIGTERM, &termAction, nil)
        sigaction(SIGHUP, &termAction, nil)

        writeStringFD(
            STDOUT_FILENO,
            ANSI.enterAlt + ANSI.hideCursor + ANSI.enablePaste + ANSI.clearScreen
        )
        return true
    }

    func leave() {
        guard active else { return }
        active = false
        restoreTerminalSignalSafe()
    }

    deinit {
        leave()
    }
}

// MARK: - Terminal Input Event Parser (UTF-8, Arrows, Bracketed Paste, SGR Mouse)

enum TUIEvent: Equatable {
    case char(Character)
    case enter
    case escape
    case backspace
    case delete
    case tab
    case shiftTab
    case up, down, left, right
    case home, end, pageUp, pageDown
    case ctrl(Character)
    case paste(String)
    case mouseWheel(delta: Int, col: Int, row: Int)
    case mouseClick(col: Int, row: Int)
    case resize
    case timeout
    case eof
}

final class InputReader {
    private var buffer: [UInt8] = []
    private let fd: Int32

    init(fd: Int32 = STDIN_FILENO) {
        self.fd = fd
    }

    private func pollForData(timeoutMs: Int32) -> Int32 {
        var pfd = pollfd(fd: fd, events: Int16(POLLIN), revents: 0)
        return Darwin.poll(&pfd, 1, timeoutMs)
    }

    private func readMore(timeoutMs: Int32) -> Int {
        let ready = pollForData(timeoutMs: timeoutMs)
        if ready <= 0 { return Int(ready) }
        var tmp = [UInt8](repeating: 0, count: 1024)
        let n = Darwin.read(fd, &tmp, tmp.count)
        if n > 0 {
            buffer.append(contentsOf: tmp[0..<n])
            return n
        }
        return n == 0 ? -999 : -1 // -999 = EOF
    }

    func nextEvent(timeoutMs: Int32 = 200) -> TUIEvent {
        if gWinchFlag != 0 {
            gWinchFlag = 0
            return .resize
        }
        if gTerminateFlag != 0 {
            return .eof
        }

        if buffer.isEmpty {
            let res = readMore(timeoutMs: timeoutMs)
            if gWinchFlag != 0 {
                gWinchFlag = 0
                return .resize
            }
            if gTerminateFlag != 0 || res == -999 {
                return .eof
            }
            if buffer.isEmpty {
                return .timeout
            }
        }

        let b0 = buffer[0]

        // ESC or escape sequence (75ms wait tolerates mobile/SSH packet jitter)
        if b0 == 0x1B {
            if buffer.count == 1 {
                _ = readMore(timeoutMs: 75)
            }
            if buffer.count == 1 {
                buffer.removeFirst()
                return .escape
            }
            let b1 = buffer[1]
            if b1 == UInt8(ascii: "[") {
                return parseCSI()
            } else if b1 == UInt8(ascii: "O") {
                if buffer.count < 3 { _ = readMore(timeoutMs: 40) }
                if buffer.count >= 3 {
                    let b2 = buffer[2]
                    buffer.removeFirst(3)
                    switch b2 {
                    case UInt8(ascii: "A"): return .up
                    case UInt8(ascii: "B"): return .down
                    case UInt8(ascii: "C"): return .right
                    case UInt8(ascii: "D"): return .left
                    case UInt8(ascii: "H"): return .home
                    case UInt8(ascii: "F"): return .end
                    default: return .timeout
                    }
                }
                buffer.removeFirst(min(2, buffer.count))
                return .timeout
            } else {
                // Unknown Alt/Meta sequence (e.g. ESC+d): swallow both bytes so trailing char never mutates state!
                buffer.removeFirst(min(2, buffer.count))
                return .timeout
            }
        }

        // Control characters
        if b0 == 0x0D || b0 == 0x0A {
            buffer.removeFirst()
            return .enter
        }
        if b0 == 0x09 {
            buffer.removeFirst()
            return .tab
        }
        if b0 == 0x7F || b0 == 0x08 {
            buffer.removeFirst()
            return .backspace
        }
        if b0 >= 0x01 && b0 <= 0x1A {
            buffer.removeFirst()
            let ch = Character(UnicodeScalar(UInt32(b0) + 96)!)
            return .ctrl(ch)
        }
        if b0 < 0x20 {
            buffer.removeFirst()
            return .timeout
        }

        // UTF-8 sequence
        let expectedLen: Int
        if b0 < 0x80 {
            expectedLen = 1
        } else if (b0 & 0xE0) == 0xC0 {
            expectedLen = 2
        } else if (b0 & 0xF0) == 0xE0 {
            expectedLen = 3
        } else if (b0 & 0xF8) == 0xF0 {
            expectedLen = 4
        } else {
            buffer.removeFirst()
            return .timeout
        }

        while buffer.count < expectedLen {
            let n = readMore(timeoutMs: 20)
            if n <= 0 { break }
        }
        let take = min(expectedLen, buffer.count)
        let slice = Array(buffer[0..<take])
        buffer.removeFirst(take)
        if let str = String(bytes: slice, encoding: .utf8), let ch = str.first {
            return .char(ch)
        }
        return .timeout
    }

    private func parseCSI() -> TUIEvent {
        // buffer starts with 0x1B, '['
        var idx = 2
        var attempts = 0
        while true {
            while idx < buffer.count {
                let b = buffer[idx]
                if b >= 0x40 && b <= 0x7E {
                    let params = Array(buffer[2..<idx])
                    let finalByte = b
                    buffer.removeFirst(idx + 1)
                    return interpretCSI(params: params, finalByte: finalByte)
                }
                idx += 1
                if idx > 64 {
                    buffer.removeFirst(min(idx, buffer.count))
                    return .timeout
                }
            }
            attempts += 1
            if attempts > 5 || readMore(timeoutMs: 45) <= 0 {
                // Drop incomplete CSI cleanly without emitting a spurious key
                buffer.removeFirst(min(idx, buffer.count))
                return .timeout
            }
        }
    }

    private func interpretCSI(params: [UInt8], finalByte: UInt8) -> TUIEvent {
        let paramStr = String(bytes: params, encoding: .ascii) ?? ""

        // Bracketed paste start: ESC [ 200 ~
        if finalByte == UInt8(ascii: "~") && paramStr == "200" {
            return readBracketedPaste()
        }

        // SGR mouse: ESC [ < btn ; col ; row M/m
        if paramStr.hasPrefix("<") && (finalByte == UInt8(ascii: "M") || finalByte == UInt8(ascii: "m")) {
            let parts = paramStr.dropFirst().split(separator: ";")
            if parts.count == 3,
               let btn = Int(parts[0]),
               let col = Int(parts[1]),
               let row = Int(parts[2]) {
                let isPress = (finalByte == UInt8(ascii: "M"))
                if (btn & 64) != 0 {
                    // Wheel up = 64, wheel down = 65
                    let delta = (btn & 1) == 0 ? -1 : 1
                    return .mouseWheel(delta: delta, col: col, row: row)
                }
                if isPress && (btn & 3) == 0 && (btn & 32) == 0 {
                    return .mouseClick(col: col, row: row)
                }
            }
            return .timeout
        }

        switch finalByte {
        case UInt8(ascii: "A"): return .up
        case UInt8(ascii: "B"): return .down
        case UInt8(ascii: "C"): return .right
        case UInt8(ascii: "D"): return .left
        case UInt8(ascii: "H"): return .home
        case UInt8(ascii: "F"): return .end
        case UInt8(ascii: "Z"): return .shiftTab
        case UInt8(ascii: "~"):
            switch paramStr {
            case "1", "7": return .home
            case "3":      return .delete
            case "4", "8": return .end
            case "5":      return .pageUp
            case "6":      return .pageDown
            default:       return .timeout
            }
        default:
            return .timeout
        }
    }

    private func readBracketedPaste() -> TUIEvent {
        let endMarker: [UInt8] = [0x1B, UInt8(ascii: "["), UInt8(ascii: "2"), UInt8(ascii: "0"), UInt8(ascii: "1"), UInt8(ascii: "~")]
        var pasted: [UInt8] = []
        var idleReads = 0

        while true {
            if let range = findSubsequence(endMarker, in: buffer) {
                pasted.append(contentsOf: buffer[0..<range.lowerBound])
                buffer.removeFirst(range.upperBound)
                break
            }
            if buffer.count > endMarker.count {
                let keep = endMarker.count - 1
                let safeCount = buffer.count - keep
                pasted.append(contentsOf: buffer[0..<safeCount])
                buffer.removeFirst(safeCount)
            }
            let n = readMore(timeoutMs: 100)
            if n == -999 {
                pasted.append(contentsOf: buffer)
                buffer.removeAll()
                break
            } else if n <= 0 {
                idleReads += 1
                if idleReads >= 20 {
                    pasted.append(contentsOf: buffer)
                    buffer.removeAll()
                    break
                }
            } else {
                idleReads = 0
            }
        }

        let str = String(decoding: pasted, as: UTF8.self)
        return .paste(str)
    }

    private func findSubsequence(_ needle: [UInt8], in haystack: [UInt8]) -> Range<Int>? {
        guard !needle.isEmpty, haystack.count >= needle.count else { return nil }
        let limit = haystack.count - needle.count
        for i in 0...limit {
            var match = true
            for j in 0..<needle.count {
                if haystack[i + j] != needle[j] {
                    match = false
                    break
                }
            }
            if match {
                return i..<(i + needle.count)
            }
        }
        return nil
    }
}

// MARK: - CLI Modes (`thunk --help`, `thunk ls`, `thunk up`)

struct CLIOptions {
    var weekId: String? = nil
    var json: Bool = false
    var plain: Bool = false
    var stateFilter: Stem? = nil
    var tagFilter: TriageTag? = nil
    var error: String? = nil
}

func parseCLIOptions(_ args: [String]) -> CLIOptions {
    var opts = CLIOptions()
    var i = 0
    while i < args.count {
        let arg = args[i]
        if arg == "--json" {
            opts.json = true
        } else if arg == "--plain" {
            opts.plain = true
        } else if arg == "--week" || arg == "-w" {
            guard i + 1 < args.count else {
                opts.error = "missing value for \(arg) (expected YYYY-Www)"
                return opts
            }
            i += 1
            let val = args[i].uppercased()
            guard WeekHelper.isValidWeekId(val) else {
                opts.error = "invalid week '\(args[i])' (expected YYYY-Www)"
                return opts
            }
            opts.weekId = val
        } else if arg.hasPrefix("--week=") {
            let raw = String(arg.dropFirst("--week=".count))
            let val = raw.uppercased()
            guard WeekHelper.isValidWeekId(val) else {
                opts.error = "invalid week '\(raw)' (expected YYYY-Www)"
                return opts
            }
            opts.weekId = val
        } else if arg == "--state" {
            guard i + 1 < args.count else {
                opts.error = "missing value for --state (error|blocked|working|done|idle)"
                return opts
            }
            i += 1
            guard let stem = Stem.parseStateName(args[i]) else {
                opts.error = "invalid state '\(args[i])' (use error, blocked, working, done, or idle)"
                return opts
            }
            opts.stateFilter = stem
        } else if arg.hasPrefix("--state=") {
            let raw = String(arg.dropFirst("--state=".count))
            guard let stem = Stem.parseStateName(raw) else {
                opts.error = "invalid state '\(raw)' (use error, blocked, working, done, or idle)"
                return opts
            }
            opts.stateFilter = stem
        } else if arg == "--tag" {
            guard i + 1 < args.count else {
                opts.error = "missing value for --tag (team|keep|drop)"
                return opts
            }
            i += 1
            guard let tag = TriageTag.parseName(args[i]) else {
                opts.error = "invalid tag '\(args[i])' (use team, keep, or drop)"
                return opts
            }
            opts.tagFilter = tag
        } else if arg.hasPrefix("--tag=") {
            let raw = String(arg.dropFirst("--tag=".count))
            guard let tag = TriageTag.parseName(raw) else {
                opts.error = "invalid tag '\(raw)' (use team, keep, or drop)"
                return opts
            }
            opts.tagFilter = tag
        } else {
            opts.error = "unknown option '\(arg)' (run 'thunk --help' for usage)"
            return opts
        }
        i += 1
    }
    return opts
}

func sanitizePastedText(_ raw: String, allowNewlines: Bool) -> String {
    let normalized = raw
        .replacingOccurrences(of: "\r\n", with: "\n")
        .replacingOccurrences(of: "\r", with: "\n")
    var out = ""
    out.reserveCapacity(normalized.count)
    for scalar in normalized.unicodeScalars {
        let v = scalar.value
        if scalar == "\t" {
            out.append("  ")
        } else if scalar == "\n" {
            out.append(allowNewlines ? "\n" : " ")
        } else if v < 0x20 || v == 0x7F {
            continue // Strip ESC and C0 control chars
        } else {
            out.unicodeScalars.append(scalar)
        }
    }
    return out
}

func runCLICapture(_ args: [String]) -> Int32 {
    var weekId = WeekHelper.weekId()
    var stemOverride: Stem? = nil
    var textParts: [String] = []

    var i = 0
    while i < args.count {
        let arg = args[i]
        if (arg == "--week" || arg == "-w"), i + 1 < args.count {
            i += 1
            let val = args[i].uppercased()
            guard WeekHelper.isValidWeekId(val) else {
                fputs("thunk capture: invalid week '\(args[i])' (expected YYYY-Www)\n", stderr)
                return 1
            }
            weekId = val
        } else if arg.hasPrefix("--week=") {
            let raw = String(arg.dropFirst("--week=".count))
            let val = raw.uppercased()
            guard WeekHelper.isValidWeekId(val) else {
                fputs("thunk capture: invalid week '\(raw)' (expected YYYY-Www)\n", stderr)
                return 1
            }
            weekId = val
        } else if arg == "--state", i + 1 < args.count {
            i += 1
            guard let st = Stem.parseStateName(args[i]) else {
                fputs("thunk capture: invalid state '\(args[i])'\n", stderr)
                return 1
            }
            stemOverride = st
        } else if arg.hasPrefix("--state=") {
            let raw = String(arg.dropFirst("--state=".count))
            guard let st = Stem.parseStateName(raw) else {
                fputs("thunk capture: invalid state '\(raw)'\n", stderr)
                return 1
            }
            stemOverride = st
        } else if arg == "--" {
            textParts.append(contentsOf: args[(i + 1)...])
            break
        } else {
            textParts.append(arg)
        }
        i += 1
    }

    var inlineText = textParts.joined(separator: " ")
    if inlineText.isEmpty && isatty(STDIN_FILENO) == 0 {
        let data = FileHandle.standardInput.readDataToEndOfFile()
        inlineText = String(data: data, encoding: .utf8) ?? ""
    }

    let cleaned = sanitizePastedText(inlineText, allowNewlines: true)
        .trimmingCharacters(in: .whitespacesAndNewlines)

    // Non-interactive quick capture (phone CLI or pipe): append to Inbox and exit immediately!
    if !cleaned.isEmpty {
        let store = ScratchFileStore(weekId: weekId)
        let doc = store.loadCurrent()
        let foldStore = FoldStore()
        let engine = ThunkEngine(document: doc, foldedKeys: foldStore.foldedKeys(for: doc.weekId))
        let lines = cleaned.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        let ts = df.string(from: Date())
        for (idx, line) in lines.enumerated() {
            let payload = idx == 0 ? "\(ts) \(line)" : line
            let bullet = BulletItem(indent: 0, stem: stemOverride, text: payload)
            engine.document.columns[0].entries.append(.item(bullet))
        }
        store.flushPendingSave(document: engine.document)
        let countStr = lines.count == 1 ? "1 item" : "\(lines.count) items"
        writeStringFD(STDOUT_FILENO, "captured \(countStr) to \(weekId.lowercased()) inbox\n")
        return 0
    }

    // No text provided: interactive one-shot capture TUI (exits cleanly once edit finishes)
    let tui = ThunkTUI(weekId: weekId, startInCapture: true)
    return tui.run()
}

func printCLIHelp() {
    let text = """
    thunk — native macOS & terminal scratchpad (~/notes/scratch/YYYY-Www.md)

    usage:
      thunk                           open interactive TUI (or ls --plain when piped)
      thunk top [--week YYYY-Www]     open full-screen interactive TUI
      thunk capture [text...]         quick-append to Inbox (or one-shot TUI capture if empty)
      thunk -c [text...]              short alias for capture
      thunk up  [--week YYYY-Www]     inline ANSI-16 overview printed to scrollback
      thunk ls  [options]             structured output for scripts & agents
        --json                        JSON output
        --plain                       plain text output (no ANSI escapes)
        --state <state>               filter: error|blocked|working|done|idle
        --tag <tag>                   filter: team|keep|drop
        --week <YYYY-Www>             target ISO week (default: current week)
      thunk --help | -h               show this help

    gui daemon:
      thunk --daemon                  run macOS floating AppKit daemon
      thunk --toggle | --capture | --palette | --show
      thunk --self-test               run self-test suite
      thunk --snapshot <phase> <out.png>
    """
    print(text)
}

private struct FilteredColumnView {
    let index: Int
    let column: ThreadColumn
    let items: [(entryIndex: Int, bullet: BulletItem)]
}

private func filterColumns(
    document: ThunkDocument,
    stateFilter: Stem?,
    tagFilter: TriageTag?
) -> [FilteredColumnView] {
    var result: [FilteredColumnView] = []
    for (colIdx, col) in document.columns.enumerated() {
        if let tag = tagFilter, col.triage != tag {
            continue
        }
        let allItems: [(Int, BulletItem)] = col.entries.enumerated().compactMap { idx, entry in
            if case .item(let b) = entry { return (idx, b) }
            return nil
        }
        if let st = stateFilter {
            if col.stem == st {
                result.append(FilteredColumnView(index: colIdx, column: col, items: allItems))
            } else {
                let matching = allItems.filter { $0.1.stem == st }
                if !matching.isEmpty {
                    result.append(FilteredColumnView(index: colIdx, column: col, items: matching))
                }
            }
        } else {
            result.append(FilteredColumnView(index: colIdx, column: col, items: allItems))
        }
    }
    return result
}

func formatCLIList(
    document: ThunkDocument,
    filePath: String,
    foldedKeys: Set<String>,
    options: CLIOptions
) -> String {
    let filtered = filterColumns(
        document: document,
        stateFilter: options.stateFilter,
        tagFilter: options.tagFilter
    )

    if options.json {
        var threadsJSON: [[String: Any]] = []
        var totalItems = 0
        var stateCounts: [String: Int] = [
            "error": 0, "blocked": 0, "working": 0, "done": 0, "idle": 0
        ]

        for entry in filtered {
            let col = entry.column
            stateCounts[col.stem.stateName, default: 0] += 1
            var itemsJSON: [[String: Any]] = []
            for (eIdx, bullet) in entry.items {
                totalItems += 1
                if let st = bullet.stem {
                    stateCounts[st.stateName, default: 0] += 1
                }
                let isFolded = col.descendantCount(at: eIdx) > 0 &&
                    foldedKeys.contains(bullet.foldKey(columnTitle: col.title))
                var obj: [String: Any] = [
                    "index": eIdx,
                    "indent": bullet.indent,
                    "text": bullet.text,
                    "folded": isFolded
                ]
                obj["state"] = bullet.stem?.stateName ?? NSNull()
                obj["stem"] = bullet.stem?.rawValue ?? NSNull()
                itemsJSON.append(obj)
            }
            var colObj: [String: Any] = [
                "index": entry.index,
                "title": col.title,
                "isInbox": col.isInbox,
                "state": col.stem.stateName,
                "stem": col.stem.rawValue,
                "items": itemsJSON
            ]
            colObj["tag"] = col.triage?.shortName ?? NSNull()
            threadsJSON.append(colObj)
        }

        let payload: [String: Any] = [
            "week": document.weekId,
            "path": filePath,
            "threads": threadsJSON,
            "counts": [
                "threads": filtered.count,
                "items": totalItems,
                "error": stateCounts["error"] ?? 0,
                "blocked": stateCounts["blocked"] ?? 0,
                "working": stateCounts["working"] ?? 0,
                "done": stateCounts["done"] ?? 0,
                "idle": stateCounts["idle"] ?? 0
            ]
        ]

        if let data = try? JSONSerialization.data(
            withJSONObject: payload,
            options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        ), let str = String(data: data, encoding: .utf8) {
            return str + "\n"
        }
        return "{}\n"
    }

    // Plain text output (zero ANSI escapes)
    var lines: [String] = []
    if filtered.isEmpty {
        lines.append("# \(document.weekId) (0 matches)")
        return lines.joined(separator: "\n") + "\n"
    }
    lines.append("# \(document.weekId)")
    for entry in filtered {
        lines.append("")
        lines.append(entry.column.serializeHeader())
        for (_, bullet) in entry.items {
            lines.append(contentsOf: entry.column.serializeEntry(.item(bullet)))
        }
    }
    return lines.joined(separator: "\n") + "\n"
}

func runCLIList(_ args: [String]) -> Int32 {
    let opts = parseCLIOptions(args)
    if let err = opts.error {
        fputs("thunk ls: \(err)\n", stderr)
        return 1
    }
    let weekId = opts.weekId ?? WeekHelper.weekId()
    let store = ScratchFileStore(weekId: weekId)
    let doc = store.loadCurrent()
    let foldStore = FoldStore()
    let out = formatCLIList(
        document: doc,
        filePath: store.fileURL().path,
        foldedKeys: foldStore.foldedKeys(for: doc.weekId),
        options: opts
    )
    writeStringFD(STDOUT_FILENO, out)
    return 0
}

func formatCLIUp(
    document: ThunkDocument,
    foldedKeys: Set<String>,
    cols: Int,
    useColor: Bool
) -> String {
    let width = max(40, cols)
    let engine = ThunkEngine(document: document, foldedKeys: foldedKeys)

    func c(_ code: String, _ text: String) -> String {
        useColor ? "\(code)\(text)\(ANSI.reset)" : text
    }

    var totalItems = 0
    var counts: [Stem: Int] = [.error: 0, .blocked: 0, .working: 0, .done: 0, .idle: 0]
    for col in document.columns {
        counts[col.stem, default: 0] += 1
        for entry in col.entries {
            if case .item(let b) = entry {
                totalItems += 1
                if let st = b.stem { counts[st, default: 0] += 1 }
            }
        }
    }

    var out: [String] = []

    // Header line (lowercase chrome)
    let threadWord = document.columns.count == 1 ? "thread" : "threads"
    let itemWord = totalItems == 1 ? "item" : "items"
    let leftHeader = c(ANSI.bold, "thunk") +
        c(ANSI.dim, " · \(document.weekId.lowercased()) · \(document.columns.count) \(threadWord) · \(totalItems) \(itemWord)")

    var summaryParts: [String] = []
    for st in [Stem.error, .blocked, .working, .done] {
        let n = counts[st] ?? 0
        if n > 0 {
            summaryParts.append(c(st.ansiColor, "\(st.rawValue)\(n)"))
        }
    }
    let rightHeader = summaryParts.joined(separator: " ")
    let leftW = DisplayWidth.visibleWidthStrippingANSI(leftHeader)
    let rightW = DisplayWidth.visibleWidthStrippingANSI(rightHeader)
    if !rightHeader.isEmpty && leftW + 2 + rightW <= width {
        out.append(leftHeader + String(repeating: " ", count: width - leftW - rightW) + rightHeader)
    } else if !rightHeader.isEmpty {
        out.append(leftHeader + "  " + rightHeader)
    } else {
        out.append(leftHeader)
    }

    let barWidth = min(width, 72)
    var signalCounts: [StatusSignal: Int] = [:]
    for (st, n) in counts where n > 0 {
        signalCounts[st.signal] = n
    }
    let segments = TUIGrammar.ledgerSegments(counts: signalCounts, width: barWidth)
    if segments.isEmpty {
        out.append(c(ANSI.dim, String(repeating: String(TUIGrammar.hairline), count: barWidth)))
    } else {
        let barStr = segments.map { seg in
            c(seg.signal.ansiForegroundSGR, String(repeating: String(seg.signal.tuiBar), count: seg.width))
        }.joined(separator: " ")
        out.append(barStr)
    }

    for colIdx in document.columns.indices {
        let col = document.columns[colIdx]
        let visRows = engine.visibleRows(for: colIdx)
        let itemCount = col.entries.reduce(0) { $0 + ($1.item != nil ? 1 : 0) }
        var header = "\(c(col.stem.ansiColor, col.stem.rawValue)) \(c(ANSI.bold, col.title))"
        if let tag = col.triage {
            header += " \(c(tag.ansiColor, tag.rawValue))"
        }
        header += " \(c(ANSI.dim, "(\(itemCount))"))"
        out.append(header)

        if visRows.count <= 1 {
            out.append(c(ANSI.dim, "  (empty)"))
            continue
        }

        for row in visRows.dropFirst() {
            guard let bullet = row.item else { continue }
            let indentGuides = String(repeating: c(ANSI.dim, "│ "), count: bullet.indent)
            let stemPart: String
            if let st = bullet.stem {
                stemPart = "\(c(st.ansiColor, st.rawValue)) "
            } else {
                stemPart = c(ANSI.dim, "· ")
            }
            let foldSuffix = row.isFolded ? " " + c(ANSI.dim, "▸ \(row.hiddenDescendantCount)") : ""
            let foldSuffixW = row.isFolded ? DisplayWidth.width(of: " ▸ \(row.hiddenDescendantCount)") : 0

            let prefixW = 2 + bullet.indent * 2 + 2
            let availW = max(12, width - prefixW)
            let wrapped = DisplayWidth.wrap(bullet.text, maxWidth: availW)
            for (lineIdx, seg) in wrapped.enumerated() {
                let lead = lineIdx == 0
                    ? "  \(indentGuides)\(stemPart)"
                    : "  \(indentGuides)  "
                if lineIdx == wrapped.count - 1 && row.isFolded {
                    if seg.width + foldSuffixW <= availW {
                        out.append("\(lead)\(seg.text)\(foldSuffix)")
                    } else {
                        out.append("\(lead)\(DisplayWidth.truncate(seg.text, maxWidth: max(1, availW - foldSuffixW)))\(foldSuffix)")
                    }
                } else {
                    out.append("\(lead)\(seg.text)")
                }
            }
        }
    }

    return out.joined(separator: "\n") + (useColor ? ANSI.reset : "") + "\n"
}

func runCLIUp(_ args: [String]) -> Int32 {
    let opts = parseCLIOptions(args)
    if let err = opts.error {
        fputs("thunk up: \(err)\n", stderr)
        return 1
    }
    let weekId = opts.weekId ?? WeekHelper.weekId()
    let store = ScratchFileStore(weekId: weekId)
    let doc = store.loadCurrent()
    let foldStore = FoldStore()
    let (cols, _) = TerminalSession.size()
    let out = formatCLIUp(
        document: doc,
        foldedKeys: foldStore.foldedKeys(for: doc.weekId),
        cols: cols,
        useColor: !ANSI.colorDisabled
    )
    writeStringFD(STDOUT_FILENO, out)
    return 0
}

// MARK: - Full-Screen Interactive TUI (`thunk`, `thunk top`, `thunk capture`)

final class ThunkTUI {
    private let store: ScratchFileStore
    private let foldStore: FoldStore
    private var engine: ThunkEngine
    private let session = TerminalSession()
    private let reader = InputReader()

    private var cols: Int = 80
    private var rows: Int = 24
    private var running: Bool = true
    private var needsRender: Bool = true

    // Inline editor state (grapheme-safe)
    private var editChars: [Character] = []
    private var editCursor: Int = 0
    private var editIsNew: Bool = false

    // Filter / command bar state
    private var barChars: [Character] = []
    private var barCursor: Int = 0

    // Transient status message, overlays & pending delete timeout
    private var statusText: String? = nil
    private var statusExpiry: Date? = nil
    private var pendingDeleteExpiry: Date? = nil
    private var helpOpen: Bool = false
    private var lastExternalCheck: Date = Date()
    private var isDirty: Bool = false
    private let startInCapture: Bool
    private let oneShotCapture: Bool

    // Viewport scrolling state
    private var colScrollTop: [Int: Int] = [:]
    private var wideColWindowStart: Int = 0

    private let wideThreshold = TUIGrammar.wideBreakpoint

    init(weekId: String, startInCapture: Bool) {
        self.store = ScratchFileStore(weekId: weekId)
        self.foldStore = FoldStore()
        let doc = store.loadCurrent()
        self.engine = ThunkEngine(document: doc, foldedKeys: foldStore.foldedKeys(for: doc.weekId))
        self.startInCapture = startInCapture
        self.oneShotCapture = startInCapture
    }

    func run() -> Int32 {
        guard session.enter() else {
            // Non-TTY fallback: never write an empty capture stub; print plain output cleanly
            let out = formatCLIList(
                document: engine.document,
                filePath: store.fileURL().path,
                foldedKeys: engine.foldedKeys,
                options: CLIOptions(plain: true)
            )
            writeStringFD(STDOUT_FILENO, out)
            return 0
        }
        defer {
            // Only flush if a mutation is pending; never clobber GUI edits on clean read-only exit
            if isDirty {
                saveAtomic()
            }
            session.leave()
        }

        if startInCapture {
            _ = engine.insertInboxCapture()
            beginEdit(isNew: true)
        }

        let sz = TerminalSession.size()
        cols = max(20, sz.cols)
        rows = max(8, sz.rows)

        render()

        while running {
            let ev = reader.nextEvent(timeoutMs: 200)
            let now = Date()

            if let exp = statusExpiry, now >= exp {
                statusText = nil
                statusExpiry = nil
                needsRender = true
            }
            if engine.pendingDeleteKey, let exp = pendingDeleteExpiry, now >= exp {
                engine.pendingDeleteKey = false
                pendingDeleteExpiry = nil
                needsRender = true
            }

            switch ev {
            case .eof:
                // Commit any active draft on SSH hangup / SIGHUP / SIGTERM before exiting
                if case .edit = engine.mode {
                    commitCurrentEditAndExit(allowOneShotExit: false)
                }
                running = false
            case .resize:
                let newSz = TerminalSession.size()
                cols = max(20, newSz.cols)
                rows = max(8, newSz.rows)
                needsRender = true
            case .timeout:
                if engine.mode == .nav && now.timeIntervalSince(lastExternalCheck) >= 1.0 {
                    lastExternalCheck = now
                    if let updated = store.checkExternalChange() {
                        applyExternalReload(updated, announce: "reloaded from disk")
                        needsRender = true
                    }
                }
            default:
                handleEvent(ev)
                needsRender = true
            }

            if running && needsRender {
                render()
                needsRender = false
            }
        }

        return 0
    }

    // MARK: Persistence & Sync Helpers

    private func applyExternalReload(_ updated: ThunkDocument, announce: String) {
        let oldSel = engine.selection
        let oldZoom = engine.isZoomed
        let oldFilter = engine.filterQuery
        foldStore.load()
        // Rebuild engine so undo/redo stack is cleared and cannot resurrect stale pre-reload state
        engine = ThunkEngine(document: updated, foldedKeys: foldStore.foldedKeys(for: updated.weekId))
        engine.selection = oldSel
        engine.isZoomed = oldZoom
        engine.filterQuery = oldFilter
        engine.clampSelection()
        isDirty = false
        flashStatus(announce)
    }

    private func saveAtomic() {
        store.flushPendingSave(document: engine.document)
        isDirty = false
    }

    private func markDirtyAndSave() {
        isDirty = true
        saveAtomic()
    }

    private func saveFolds() {
        // Reload thunk.json first so TUI fold saves never clobber the GUI's active phase or other weeks
        foldStore.load()
        foldStore.setFoldedKeys(engine.foldedKeys, for: engine.document.weekId)
    }

    private func flashStatus(_ message: String, duration: TimeInterval = 3.5) {
        statusText = message.lowercased()
        statusExpiry = Date().addingTimeInterval(duration)
    }

    private func formatEngineDeleteStatus() {
        if let msg = engine.statusMessage {
            let cleaned = msg
                .replacingOccurrences(of: " / ⌘Z to", with: "")
                .lowercased()
            flashStatus(cleaned)
        }
    }

    // MARK: Event Dispatch

    private func handleEvent(_ ev: TUIEvent) {
        if case .ctrl("c") = ev {
            if case .edit = engine.mode {
                commitCurrentEditAndExit(allowOneShotExit: false)
            }
            running = false
            return
        }

        switch engine.mode {
        case .nav:
            handleNavEvent(ev)
        case .edit:
            handleEditEvent(ev)
        case .filter:
            handleFilterEvent(ev)
        case .command:
            handleCommandEvent(ev)
        }
    }

    private func performDeleteFocused() {
        if engine.deleteFocused() {
            markDirtyAndSave()
        }
        formatEngineDeleteStatus()
    }

    // MARK: NAV Mode

    private func handleNavEvent(_ ev: TUIEvent) {
        if case .mouseWheel(let delta, _, _) = ev {
            engine.moveRow(delta: delta)
            return
        }
        if case .mouseClick = ev {
            return
        }

        if helpOpen {
            if ev == .escape || ev == .char("?") || ev == .char("q") {
                helpOpen = false
            }
            return
        }

        // Esc unwind ladder (never accidentally quits SSH on stray Esc)
        if ev == .escape {
            if engine.pendingDeleteKey {
                engine.pendingDeleteKey = false
                pendingDeleteExpiry = nil
                return
            }
            if !engine.filterQuery.isEmpty {
                engine.filterQuery = ""
                engine.clampSelection()
                flashStatus("filter cleared")
                return
            }
            if engine.isZoomed {
                engine.isZoomed = false
                return
            }
            return
        }

        // Handle pending 'd' for 'dd' delete
        if engine.pendingDeleteKey {
            engine.pendingDeleteKey = false
            pendingDeleteExpiry = nil
            if ev == .char("d") {
                performDeleteFocused()
                return
            }
            // Fall through to process non-'d' key normally
        }

        switch ev {
        case .left, .char("h"):
            engine.moveColumn(delta: -1)
        case .right, .char("l"):
            engine.moveColumn(delta: 1)
        case .down, .char("j"):
            engine.moveRow(delta: 1)
        case .up, .char("k"):
            engine.moveRow(delta: -1)
        case .pageDown:
            for _ in 0..<max(1, (rows - 5) / 2) { engine.moveRow(delta: 1) }
        case .pageUp:
            for _ in 0..<max(1, (rows - 5) / 2) { engine.moveRow(delta: -1) }
        case .char("H"):
            if engine.moveSubtreeHorizontal(delta: -1) { markDirtyAndSave() }
        case .char("L"):
            if engine.moveSubtreeHorizontal(delta: 1) { markDirtyAndSave() }
        case .char("J"):
            if engine.moveSubtreeVertical(delta: 1) { markDirtyAndSave() }
        case .char("K"):
            if engine.moveSubtreeVertical(delta: -1) { markDirtyAndSave() }
        case .char(">"):
            if engine.demoteSubtree() { markDirtyAndSave() }
        case .char("<"):
            if engine.promoteSubtree() { markDirtyAndSave() }
        case .tab, .char(" "):
            if engine.toggleFold() { saveFolds() }
        case .char("o"):
            _ = engine.insertSibling(below: true)
            beginEdit(isNew: true)
        case .char("O"):
            _ = engine.insertSibling(below: false)
            beginEdit(isNew: true)
        case .char("a"):
            _ = engine.insertInboxCapture()
            beginEdit(isNew: true)
        case .char("i"), .enter:
            beginEdit(isNew: false)
        case .char("n"):
            _ = engine.createNewThread()
            beginEdit(isNew: true)
        case .char("s"):
            if engine.cycleStem(clearItemStem: false) { markDirtyAndSave() }
        case .char("S"):
            if engine.cycleStem(clearItemStem: true) { markDirtyAndSave() }
        case .char("1"):
            if engine.toggleTriage(.team) { markDirtyAndSave() }
        case .char("2"):
            if engine.toggleTriage(.keep) { markDirtyAndSave() }
        case .char("3"):
            if engine.toggleTriage(.drop) { markDirtyAndSave() }
        case .char("d"):
            engine.pendingDeleteKey = true
            pendingDeleteExpiry = Date().addingTimeInterval(1.5)
        case .ctrl("d"):
            performDeleteFocused()
        case .backspace, .delete:
            // Never delete on plain Backspace!
            flashStatus("use dd or ctrl-d to delete · u undo")
        case .char("u"):
            if engine.undo() {
                markDirtyAndSave()
                flashStatus("undo")
            } else {
                flashStatus("nothing to undo")
            }
        case .char("U"), .ctrl("r"):
            if engine.redo() {
                markDirtyAndSave()
                flashStatus("redo")
            } else {
                flashStatus("nothing to redo")
            }
        case .char("y"):
            let (md, label) = engine.focusedMarkdown()
            if !md.isEmpty {
                let b64 = Data(md.utf8).base64EncodedString()
                writeStringFD(STDOUT_FILENO, "\u{1B}]52;c;\(b64)\u{07}")
                flashStatus(label)
            }
        case .char("z"):
            engine.isZoomed.toggle()
        case .char("?"):
            helpOpen.toggle()
        case .char("/"):
            engine.mode = .filter
            barChars = Array(engine.filterQuery)
            barCursor = barChars.count
        case .char(":"):
            engine.mode = .command
            barChars = []
            barCursor = 0
        case .char("q"):
            running = false
        default:
            break
        }
    }

    // MARK: EDIT Mode

    private func currentFocusedText() -> String {
        guard engine.selection.colIndex < engine.document.columns.count else { return "" }
        let col = engine.document.columns[engine.selection.colIndex]
        if let eIdx = engine.selection.entryIndex,
           eIdx < col.entries.count,
           case .item(let bullet) = col.entries[eIdx] {
            return bullet.text
        }
        return col.title
    }

    private func beginEdit(isNew: Bool) {
        // Lock Inbox column header against renaming (matches macOS GUI)
        if !isNew && engine.selection.entryIndex == nil && engine.selection.colIndex == 0 {
            flashStatus("inbox title is locked")
            return
        }
        engine.mode = .edit(isNew: isNew)
        editIsNew = isNew
        editChars = Array(currentFocusedText())
        editCursor = editChars.count
    }

    private func commitCurrentEditAndExit(allowOneShotExit: Bool = true) {
        let text = String(editChars)
        let changed = engine.commitEdit(text: text, isNew: editIsNew)
        if changed {
            markDirtyAndSave()
        }
        engine.mode = .nav
        editChars = []
        editCursor = 0
        if allowOneShotExit && oneShotCapture {
            running = false
        }
    }

    private func handleEditEvent(_ ev: TUIEvent) {
        let isHeader = (engine.selection.entryIndex == nil)

        switch ev {
        case .escape:
            commitCurrentEditAndExit()

        case .enter:
            let text = String(editChars)
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if isHeader {
                commitCurrentEditAndExit()
            } else if editIsNew && trimmed.isEmpty {
                commitCurrentEditAndExit()
            } else if oneShotCapture {
                commitCurrentEditAndExit()
            } else {
                if engine.commitEdit(text: text, isNew: editIsNew) {
                    markDirtyAndSave()
                }
                _ = engine.insertSibling(below: true)
                beginEdit(isNew: true)
            }

        case .tab:
            guard !isHeader else { return }
            syncDraftIntoFocusedBullet()
            if engine.demoteSubtree() {
                markDirtyAndSave()
            }

        case .shiftTab:
            guard !isHeader else { return }
            syncDraftIntoFocusedBullet()
            if engine.promoteSubtree() {
                markDirtyAndSave()
            }

        case .left, .ctrl("b"):
            editCursor = max(0, editCursor - 1)
        case .right, .ctrl("f"):
            editCursor = min(editChars.count, editCursor + 1)
        case .home, .ctrl("a"):
            editCursor = 0
        case .end, .ctrl("e"):
            editCursor = editChars.count

        case .backspace:
            if editCursor > 0 {
                editChars.remove(at: editCursor - 1)
                editCursor -= 1
            }

        case .delete, .ctrl("d"):
            if editCursor < editChars.count {
                editChars.remove(at: editCursor)
            }

        case .ctrl("u"):
            if editCursor > 0 {
                editChars.removeSubrange(0..<editCursor)
                editCursor = 0
            }

        case .ctrl("k"):
            if editCursor < editChars.count {
                editChars.removeSubrange(editCursor..<editChars.count)
            }

        case .ctrl("w"):
            var idx = editCursor
            while idx > 0 && editChars[idx - 1].isWhitespace { idx -= 1 }
            while idx > 0 && !editChars[idx - 1].isWhitespace { idx -= 1 }
            if idx < editCursor {
                editChars.removeSubrange(idx..<editCursor)
                editCursor = idx
            }

        case .paste(let raw):
            let cleaned = sanitizePastedText(raw, allowNewlines: !isHeader)
            if isHeader {
                let ins = Array(cleaned)
                editChars.insert(contentsOf: ins, at: editCursor)
                editCursor += ins.count
            } else {
                let lines = cleaned.components(separatedBy: "\n")
                let nonEmpty = lines.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
                if lines.count > 1 && nonEmpty.count > 1 {
                    let prefix = String(editChars[0..<editCursor])
                    let suffix = String(editChars[editCursor..<editChars.count])
                    engine.splitPasteIntoBullets(lines: lines, currentPrefix: prefix, currentSuffix: suffix)
                    markDirtyAndSave()
                    editIsNew = false
                    editChars = Array(currentFocusedText())
                    editCursor = editChars.count
                } else {
                    let single = cleaned.trimmingCharacters(in: CharacterSet(charactersIn: "\n"))
                    let ins = Array(single)
                    editChars.insert(contentsOf: ins, at: editCursor)
                    editCursor += ins.count
                }
            }

        case .char(let ch):
            editChars.insert(ch, at: editCursor)
            editCursor += 1

        default:
            break
        }
    }

    private func syncDraftIntoFocusedBullet() {
        guard let eIdx = engine.selection.entryIndex,
              engine.selection.colIndex < engine.document.columns.count,
              eIdx < engine.document.columns[engine.selection.colIndex].entries.count,
              case .item(var bullet) = engine.document.columns[engine.selection.colIndex].entries[eIdx] else {
            return
        }
        bullet.text = String(editChars)
        engine.document.columns[engine.selection.colIndex].entries[eIdx] = .item(bullet)
        editIsNew = false
    }

    // MARK: FILTER & COMMAND Modes

    private func editBarBuffer(_ ev: TUIEvent) -> Bool {
        switch ev {
        case .left, .ctrl("b"):
            barCursor = max(0, barCursor - 1)
            return true
        case .right, .ctrl("f"):
            barCursor = min(barChars.count, barCursor + 1)
            return true
        case .home, .ctrl("a"):
            barCursor = 0
            return true
        case .end, .ctrl("e"):
            barCursor = barChars.count
            return true
        case .backspace:
            if barCursor > 0 {
                barChars.remove(at: barCursor - 1)
                barCursor -= 1
            }
            return true
        case .delete, .ctrl("d"):
            if barCursor < barChars.count {
                barChars.remove(at: barCursor)
            }
            return true
        case .ctrl("u"):
            if barCursor > 0 {
                barChars.removeSubrange(0..<barCursor)
                barCursor = 0
            }
            return true
        case .ctrl("w"):
            var idx = barCursor
            while idx > 0 && barChars[idx - 1].isWhitespace { idx -= 1 }
            while idx > 0 && !barChars[idx - 1].isWhitespace { idx -= 1 }
            if idx < barCursor {
                barChars.removeSubrange(idx..<barCursor)
                barCursor = idx
            }
            return true
        case .paste(let raw):
            let single = sanitizePastedText(raw, allowNewlines: false)
            let ins = Array(single)
            barChars.insert(contentsOf: ins, at: barCursor)
            barCursor += ins.count
            return true
        case .char(let ch):
            barChars.insert(ch, at: barCursor)
            barCursor += 1
            return true
        default:
            return false
        }
    }

    private func handleFilterEvent(_ ev: TUIEvent) {
        switch ev {
        case .escape:
            engine.filterQuery = ""
            engine.clampSelection()
            engine.mode = .nav
            barChars = []
            barCursor = 0
        case .enter:
            // Keep filter active and return to NAV so user can navigate matches
            engine.filterQuery = String(barChars)
            engine.clampSelection()
            engine.mode = .nav
            barChars = []
            barCursor = 0
        default:
            if editBarBuffer(ev) {
                engine.filterQuery = String(barChars)
                engine.clampSelection()
            }
        }
    }

    private func handleCommandEvent(_ ev: TUIEvent) {
        switch ev {
        case .escape:
            engine.mode = .nav
            barChars = []
            barCursor = 0
        case .enter:
            let raw = String(barChars)
            engine.mode = .nav
            barChars = []
            barCursor = 0
            executeCommand(raw)
        default:
            _ = editBarBuffer(ev)
        }
    }

    private func executeCommand(_ raw: String) {
        let parts = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: .whitespaces)
            .filter { !$0.isEmpty }
        guard let cmd = parts.first?.lowercased() else { return }

        switch cmd {
        case "q", "quit", "wq":
            if isDirty { saveAtomic() }
            running = false

        case "reload", "e":
            let loaded = store.loadCurrent()
            applyExternalReload(loaded, announce: "reloaded \(loaded.weekId.lowercased())")

        case "week":
            let rawArg = parts.dropFirst().first ?? WeekHelper.weekId()
            let argLower = rawArg.lowercased()
            let argUpper = rawArg.uppercased()
            let targetWeek: String
            if argLower == "prev" {
                targetWeek = WeekHelper.adjacentWeekId(from: engine.document.weekId, deltaWeeks: -1) ?? engine.document.weekId
            } else if argLower == "next" {
                targetWeek = WeekHelper.adjacentWeekId(from: engine.document.weekId, deltaWeeks: 1) ?? engine.document.weekId
            } else if argLower == "current" || argLower == "now" {
                targetWeek = WeekHelper.weekId()
            } else if WeekHelper.isValidWeekId(argUpper) {
                targetWeek = argUpper
            } else {
                flashStatus("invalid week: \(rawArg) (use prev, next, or YYYY-Www)")
                return
            }
            saveFolds()
            let loaded = store.switchWeek(to: targetWeek)
            foldStore.load()
            engine = ThunkEngine(document: loaded, foldedKeys: foldStore.foldedKeys(for: loaded.weekId))
            isDirty = false
            colScrollTop.removeAll()
            wideColWindowStart = 0
            flashStatus("switched to \(loaded.weekId.lowercased())")

        case "carry":
            let prevId = WeekHelper.adjacentWeekId(from: engine.document.weekId, deltaWeeks: -1)
            var sourceDoc: ThunkDocument? = nil
            var sourceName = ""
            if let prevId, let doc = store.loadWeek(prevId) {
                sourceDoc = doc
                sourceName = prevId
            } else {
                let earlier = store.listAvailableWeeks().first(where: { $0 < engine.document.weekId })
                if let earlier, let doc = store.loadWeek(earlier) {
                    sourceDoc = doc
                    sourceName = earlier
                }
            }
            guard let prev = sourceDoc else {
                flashStatus("no earlier week found")
                return
            }
            let carried = engine.carryUnfinished(from: prev)
            if carried.threads == 0 && carried.inboxItems == 0 {
                flashStatus("nothing new to carry from \(sourceName.lowercased())")
            } else {
                markDirtyAndSave()
                flashStatus("carried \(carried.threads) threads, \(carried.inboxItems) inbox from \(sourceName.lowercased())")
            }

        default:
            flashStatus("unknown command: \(cmd) (try week, carry, reload, q)")
        }
    }

    // MARK: Rendering (Host-Respecting ANSI-16 Frame Builder)

    private struct StyledLine {
        let content: String       // ANSI-16 styled text padded/clipped to targetWidth
    }

    private func signalCounts() -> [StatusSignal: Int] {
        var counts: [StatusSignal: Int] = [:]
        for col in engine.document.columns {
            counts[col.stem.signal, default: 0] += 1
            for entry in col.entries {
                if case .item(let b) = entry, let st = b.stem {
                    counts[st.signal, default: 0] += 1
                }
            }
        }
        return counts
    }

    private func renderLedgerRows() -> (bar: String, summary: String) {
        let counts = signalCounts()
        let isNarrow = cols <= TUIGrammar.narrowBreakpoint
        let segments = TUIGrammar.ledgerSegments(counts: counts, width: cols)

        let bar: String
        if segments.isEmpty {
            bar = "\(ANSI.dim)\(String(repeating: "·", count: cols))\(ANSI.reset)"
        } else {
            bar = segments.map { seg in
                let glyph = String(repeating: String(seg.signal.tuiBar), count: seg.width)
                return "\(seg.signal.ansiForegroundSGR)\(glyph)\(ANSI.reset)"
            }.joined(separator: " ")
        }

        // Right-aligned compact view hint on ledger summary line
        let rightPlain = isNarrow ? "[z]" : (engine.isZoomed ? "[z] split" : "[z] zoom")
        let rightStyled = engine.isZoomed ? "\(ANSI.accent)\(rightPlain)\(ANSI.reset)" : "\(ANSI.dim)\(rightPlain)\(ANSI.reset)"
        let rightW = DisplayWidth.width(of: rightPlain)
        let leftBudget = max(0, cols - rightW - 2)

        let activeSignals = StatusSignal.canonicalOrder.compactMap { sig -> (StatusSignal, Int)? in
            let n = counts[sig] ?? 0
            return n > 0 ? (sig, n) : nil
        }

        var leftStyled = ""
        var leftW = 0
        if activeSignals.isEmpty {
            let txt = DisplayWidth.truncate("0 items · all clear", maxWidth: leftBudget)
            leftStyled = "\(ANSI.dim)\(txt)\(ANSI.reset)"
            leftW = DisplayWidth.width(of: txt)
        } else {
            let fullPlain = activeSignals.map { "\($0.0.key) \($0.1)" }.joined(separator: " · ")
            let useWords = !isNarrow && DisplayWidth.width(of: fullPlain) <= leftBudget
            for (idx, (sig, n)) in activeSignals.enumerated() {
                let sep = idx > 0 ? " · " : ""
                let chip = useWords ? "\(sig.key) \(n)" : "\(sig.tuiStem) \(n)"
                let addW = DisplayWidth.width(of: sep) + DisplayWidth.width(of: chip)
                if leftW + addW > leftBudget { break }
                if !sep.isEmpty {
                    leftStyled += "\(ANSI.dim)\(sep)\(ANSI.reset)"
                }
                let color = (sig == .idle) ? ANSI.dim : sig.ansiForegroundSGR
                leftStyled += "\(color)\(chip)\(ANSI.reset)"
                leftW += addW
            }
        }

        let gap = max(1, cols - leftW - rightW)
        let summary = leftStyled + String(repeating: " ", count: gap) + rightStyled
        return (bar, summary)
    }

    private func render() {
        var frame = ANSI.hideCursor
        var cursorPos: (row: Int, col: Int)? = nil

        let visCols = engine.visibleColumnIndices()
        let isSingleCol = (cols < wideThreshold) || engine.isZoomed
        let hairline = String(repeating: String(TUIGrammar.hairline), count: cols)

        // Row 1: Calm lowercase top bar
        frame += ANSI.moveTo(row: 1, col: 1) + ANSI.clearEOL + renderTopBar(visColCount: visCols.count)
        // Row 2: Top hairline
        frame += ANSI.moveTo(row: 2, col: 1) + ANSI.clearEOL + ANSI.dim + hairline + ANSI.reset

        let footerHairlineRow = max(3, rows - 1)
        var footerHairlineStr = "\(ANSI.dim)\(hairline)\(ANSI.reset)"

        if helpOpen {
            frame += renderHelpOverlay(startRow: 3, endRow: footerHairlineRow - 1)
        } else {
            let showLedger = rows >= 14
            var nextRow = 3
            if showLedger {
                let ledger = renderLedgerRows()
                frame += ANSI.moveTo(row: nextRow, col: 1) + ANSI.clearEOL + ledger.bar
                frame += ANSI.moveTo(row: nextRow + 1, col: 1) + ANSI.clearEOL + ledger.summary
                nextRow += 2
            }

            if isSingleCol {
                // Thread tab strip (bold + underline active tab, dim inactive — no inverted boxes)
                frame += ANSI.moveTo(row: nextRow, col: 1) + ANSI.clearEOL + renderTabStrip(visCols: visCols)
                frame += ANSI.moveTo(row: nextRow + 1, col: 1) + ANSI.clearEOL + ANSI.dim + hairline + ANSI.reset

                let viewportStartRow = nextRow + 2
                let viewportHeight = max(1, footerHairlineRow - viewportStartRow)

                if visCols.isEmpty {
                    for r in 0..<viewportHeight {
                        let text = r == 1 ? "\(ANSI.dim)  no matching threads (esc to clear filter)\(ANSI.reset)" : ""
                        frame += ANSI.moveTo(row: viewportStartRow + r, col: 1) + ANSI.clearEOL + text
                    }
                } else {
                    let colIdx = visCols.contains(engine.selection.colIndex) ? engine.selection.colIndex : visCols[0]
                    let rendered = renderColumnLines(
                        colIndex: colIdx,
                        width: cols,
                        isFocusedColumn: true,
                        includeHeader: true
                    )
                    let scrollTop = adjustScrollTop(
                        colIndex: colIdx,
                        lines: rendered.lines,
                        selectedLineRange: rendered.selectedRange,
                        cursorLine: rendered.cursorLocal?.line,
                        viewportHeight: viewportHeight
                    )

                    for r in 0..<viewportHeight {
                        let lineIdx = scrollTop + r
                        let lineStr = lineIdx < rendered.lines.count ? rendered.lines[lineIdx].content : ""
                        frame += ANSI.moveTo(row: viewportStartRow + r, col: 1) + ANSI.clearEOL + lineStr
                    }

                    if let cLoc = rendered.cursorLocal {
                        let screenRow = viewportStartRow + (cLoc.line - scrollTop)
                        if screenRow >= viewportStartRow && screenRow < viewportStartRow + viewportHeight {
                            cursorPos = (screenRow, min(cols, max(1, cLoc.col + 1)))
                        }
                    }
                }
            } else {
                // Wide multi-column Board of Trees (cols >= 96 and not zoomed)
                // Clean hairline with `┬` tees on top, `│` between panes, `┴` tees on footer hairline (no `┼` grid)
                let topRuleRow = nextRow
                let headerRow = nextRow + 1
                let viewportStartRow = nextRow + 2
                let viewportHeight = max(1, footerHairlineRow - viewportStartRow)

                if visCols.isEmpty {
                    frame += ANSI.moveTo(row: topRuleRow, col: 1) + ANSI.clearEOL + ANSI.dim + hairline + ANSI.reset
                    frame += ANSI.moveTo(row: headerRow, col: 1) + ANSI.clearEOL + ANSI.dim + "  no matches" + ANSI.reset
                    for r in 0..<viewportHeight {
                        let text = r == 1 ? "\(ANSI.dim)  no matching threads (esc to clear filter)\(ANSI.reset)" : ""
                        frame += ANSI.moveTo(row: viewportStartRow + r, col: 1) + ANSI.clearEOL + text
                    }
                } else {
                    let minColW = 28
                    let maxPanes = max(1, min(visCols.count, (cols + 1) / (minColW + 1)))
                    let focusedPos = visCols.firstIndex(of: engine.selection.colIndex) ?? 0
                    if focusedPos < wideColWindowStart {
                        wideColWindowStart = focusedPos
                    } else if focusedPos >= wideColWindowStart + maxPanes {
                        wideColWindowStart = focusedPos - maxPanes + 1
                    }
                    wideColWindowStart = max(0, min(wideColWindowStart, max(0, visCols.count - maxPanes)))

                    let paneCols = Array(visCols[wideColWindowStart..<min(visCols.count, wideColWindowStart + maxPanes)])
                    let sepCount = max(0, paneCols.count - 1)
                    let availTotal = max(paneCols.count, cols - sepCount)
                    let baseW = availTotal / paneCols.count
                    let remW = availTotal % paneCols.count

                    var paneWidths: [Int] = []
                    for idx in paneCols.indices {
                        paneWidths.append(baseW + (idx < remW ? 1 : 0))
                    }

                    var topTeeRule = ""
                    var bottomTeeRule = ""
                    var headerRowStr = ""
                    var xOffset = 0
                    var paneBodies: [([StyledLine], Int)] = []

                    for (pIdx, colIdx) in paneCols.enumerated() {
                        let pw = paneWidths[pIdx]
                        let isFocusedCol = (colIdx == engine.selection.colIndex)
                        if pIdx > 0 {
                            topTeeRule += "\(ANSI.dim)\(TUIGrammar.teeDown)\(ANSI.reset)"
                            bottomTeeRule += "\(ANSI.dim)\(TUIGrammar.teeUp)\(ANSI.reset)"
                            headerRowStr += "\(ANSI.dim)\(TUIGrammar.vrule)\(ANSI.reset)"
                            xOffset += 1
                        }

                        topTeeRule += "\(ANSI.dim)\(String(repeating: String(TUIGrammar.hairline), count: pw))\(ANSI.reset)"
                        bottomTeeRule += "\(ANSI.dim)\(String(repeating: String(TUIGrammar.hairline), count: pw))\(ANSI.reset)"

                        // 1-cell breathing space inside non-first panes
                        let innerPadL = pIdx > 0 ? 1 : 0
                        let innerPadR = pIdx < paneCols.count - 1 ? 1 : 0
                        let innerW = max(10, pw - innerPadL - innerPadR)
                        let padL = String(repeating: " ", count: innerPadL)
                        let padR = String(repeating: " ", count: innerPadR)

                        let hdr = renderWideColumnHeader(colIndex: colIdx, width: innerW, isFocusedColumn: isFocusedCol)
                        headerRowStr += padL + hdr.content + padR
                        if let hdrCursorCol = hdr.cursorCol {
                            cursorPos = (headerRow, min(cols, xOffset + innerPadL + hdrCursorCol + 1))
                        }

                        let body = renderColumnLines(
                            colIndex: colIdx,
                            width: innerW,
                            isFocusedColumn: isFocusedCol,
                            includeHeader: false
                        )
                        let scrollTop = adjustScrollTop(
                            colIndex: colIdx,
                            lines: body.lines,
                            selectedLineRange: body.selectedRange,
                            cursorLine: body.cursorLocal?.line,
                            viewportHeight: viewportHeight
                        )
                        let paddedLines = body.lines.map { StyledLine(content: padL + $0.content + padR) }
                        paneBodies.append((paddedLines, scrollTop))

                        if isFocusedCol, let cLoc = body.cursorLocal {
                            let screenRow = viewportStartRow + (cLoc.line - scrollTop)
                            if screenRow >= viewportStartRow && screenRow < viewportStartRow + viewportHeight {
                                cursorPos = (screenRow, min(cols, xOffset + innerPadL + cLoc.col + 1))
                            }
                        }

                        xOffset += pw
                    }

                    footerHairlineStr = bottomTeeRule
                    frame += ANSI.moveTo(row: topRuleRow, col: 1) + ANSI.clearEOL + topTeeRule
                    frame += ANSI.moveTo(row: headerRow, col: 1) + ANSI.clearEOL + headerRowStr

                    for r in 0..<viewportHeight {
                        var rowStr = ""
                        for pIdx in paneCols.indices {
                            let pw = paneWidths[pIdx]
                            if pIdx > 0 {
                                rowStr += "\(ANSI.dim)\(TUIGrammar.vrule)\(ANSI.reset)"
                            }
                            let (lines, scrollTop) = paneBodies[pIdx]
                            let idx = scrollTop + r
                            if idx < lines.count {
                                rowStr += lines[idx].content
                            } else {
                                rowStr += String(repeating: " ", count: pw)
                            }
                        }
                        frame += ANSI.moveTo(row: viewportStartRow + r, col: 1) + ANSI.clearEOL + rowStr
                    }
                }
            }
        }

        // Row H-1: Footer hairline (terminating pane vertical rules with `┴`)
        frame += ANSI.moveTo(row: footerHairlineRow, col: 1) + ANSI.clearEOL + footerHairlineStr

        // Row H: Calm 2-part footer / filter / command / confirm bar
        let bottom = renderBottomBar()
        frame += ANSI.moveTo(row: rows, col: 1) + ANSI.clearEOL + bottom.content
        if let barCol = bottom.cursorCol {
            cursorPos = (rows, min(cols, max(1, barCol + 1)))
        }

        if let pos = cursorPos {
            frame += ANSI.moveTo(row: pos.row, col: pos.col) + ANSI.showCursor
        }

        writeStringFD(STDOUT_FILENO, frame)
    }

    private func renderTopBar(visColCount: Int) -> String {
        let modeBadge: String
        let modePlain: String
        switch engine.mode {
        case .nav:
            if helpOpen {
                modePlain = "keys"
                modeBadge = "\(ANSI.accent)keys\(ANSI.reset)"
            } else if engine.pendingDeleteKey {
                modePlain = "dd?"
                modeBadge = "\(ANSI.bold)\(ANSI.red)dd?\(ANSI.reset)"
            } else {
                modePlain = "nav"
                modeBadge = "\(ANSI.dim)nav\(ANSI.reset)"
            }
        case .edit:
            modePlain = "edit"
            modeBadge = "\(ANSI.bold)\(ANSI.blue)edit\(ANSI.reset)"
        case .filter:
            modePlain = "/ filter"
            modeBadge = "\(ANSI.bold)\(ANSI.accent)/ filter\(ANSI.reset)"
        case .command:
            modePlain = ": cmd"
            modeBadge = "\(ANSI.bold)\(ANSI.accent): cmd\(ANSI.reset)"
        }

        let weekLower = engine.document.weekId.lowercased()
        let threadWord = visColCount == 1 ? "thread" : "threads"
        var metaParts = [weekLower]
        if cols >= 44 {
            metaParts.append("\(visColCount) \(threadWord)")
        }
        if engine.isZoomed && cols >= 54 {
            metaParts.append("zoom")
        }

        let leftPlain = "thunk  " + metaParts.joined(separator: " · ")
        let rightW = DisplayWidth.width(of: modePlain)
        let maxLeftW = max(10, cols - rightW - 2)

        let leftStyled: String
        let actualLeftW: Int
        if DisplayWidth.width(of: leftPlain) <= maxLeftW {
            leftStyled = "\(ANSI.bold)thunk\(ANSI.reset)\(ANSI.dim)  \(metaParts.joined(separator: " · "))\(ANSI.reset)"
            actualLeftW = DisplayWidth.width(of: leftPlain)
        } else {
            let shortMeta = DisplayWidth.truncate("  \(weekLower)", maxWidth: max(0, maxLeftW - 5))
            leftStyled = "\(ANSI.bold)thunk\(ANSI.reset)\(ANSI.dim)\(shortMeta)\(ANSI.reset)"
            actualLeftW = 5 + DisplayWidth.width(of: shortMeta)
        }

        let gap = max(1, cols - actualLeftW - rightW)
        return leftStyled + String(repeating: " ", count: gap) + modeBadge
    }

    private func renderTabStrip(visCols: [Int]) -> String {
        guard !visCols.isEmpty else {
            return "\(ANSI.dim)no threads\(ANSI.reset)"
        }

        let focusedIdx = visCols.firstIndex(of: engine.selection.colIndex) ?? 0
        let maxTabTitleW = cols < 64 ? 14 : 22

        struct TabItem {
            let colIndex: Int
            let isFocused: Bool
            let plainWidth: Int
            let styled: String
        }

        let tabs: [TabItem] = visCols.map { colIdx in
            let col = engine.document.columns[colIdx]
            let isFocused = (colIdx == engine.selection.colIndex)
            let rawTitle = col.title.isEmpty ? "untitled" : col.title
            let title = DisplayWidth.truncate(rawTitle, maxWidth: maxTabTitleW)
            let titleW = DisplayWidth.width(of: title)
            let plainW = 1 + 1 + titleW
            if isFocused {
                // Grammar: active tab uses bold + underline (never a heavy inverted [box])
                let styled = "\(col.stem.ansiColor)\(col.stem.rawValue)\(ANSI.reset) \(ANSI.activeTab)\(title)\(ANSI.reset)"
                return TabItem(colIndex: colIdx, isFocused: true, plainWidth: plainW, styled: styled)
            } else {
                let styled = "\(col.stem.ansiColor)\(col.stem.rawValue)\(ANSI.reset) \(ANSI.dim)\(title)\(ANSI.reset)"
                return TabItem(colIndex: colIdx, isFocused: false, plainWidth: plainW, styled: styled)
            }
        }

        var start = focusedIdx
        var end = focusedIdx
        var usedW = tabs[focusedIdx].plainWidth

        while true {
            var expanded = false
            if end + 1 < tabs.count {
                let need = 2 + tabs[end + 1].plainWidth
                let reserveLeft = start > 0 ? 2 : 0
                let reserveRight = (end + 1 < tabs.count - 1) ? 2 : 0
                if usedW + need + reserveLeft + reserveRight <= cols {
                    end += 1
                    usedW += need
                    expanded = true
                }
            }
            if start > 0 {
                let need = 2 + tabs[start - 1].plainWidth
                let reserveLeft = (start - 1 > 0) ? 2 : 0
                let reserveRight = (end < tabs.count - 1) ? 2 : 0
                if usedW + need + reserveLeft + reserveRight <= cols {
                    start -= 1
                    usedW += need
                    expanded = true
                }
            }
            if !expanded { break }
        }

        var parts: [String] = []
        if start > 0 {
            parts.append("\(ANSI.dim)‹\(ANSI.reset)")
        }
        for i in start...end {
            parts.append(tabs[i].styled)
        }
        if end < tabs.count - 1 {
            parts.append("\(ANSI.dim)›\(ANSI.reset)")
        }

        return parts.joined(separator: "  ")
    }

    private func renderWideColumnHeader(
        colIndex: Int,
        width: Int,
        isFocusedColumn: Bool
    ) -> (content: String, cursorCol: Int?) {
        let col = engine.document.columns[colIndex]
        let isHeaderSelected = isFocusedColumn && engine.selection.entryIndex == nil
        let isEditingHeader = isHeaderSelected && {
            if case .edit = engine.mode { return true }
            return false
        }()

        // Grammar Row Anatomy: Col 0 = physical stem, Col 1 = breathing space, Col 2+ = title
        let prefixW = 2

        if isEditingHeader {
            let textW = max(1, width - prefixW)
            let full = String(editChars)
            let cursorDisplayOffset = DisplayWidth.width(of: String(editChars[0..<editCursor]))
            var visibleSlice = full
            var relCursor = cursorDisplayOffset
            if cursorDisplayOffset >= textW {
                let skipTarget = cursorDisplayOffset - textW + 1
                var skipped = 0
                var startIdx = 0
                while startIdx < editChars.count && skipped < skipTarget {
                    skipped += DisplayWidth.charWidth(editChars[startIdx])
                    startIdx += 1
                }
                visibleSlice = String(editChars[startIdx..<editChars.count])
                relCursor = cursorDisplayOffset - skipped
            }
            let clipped = DisplayWidth.truncate(visibleSlice, maxWidth: textW, ellipsis: "")
            let padded = DisplayWidth.padRight(clipped, to: textW)
            let styled = "\(ANSI.bold)\(col.stem.ansiColor)\(col.stem.rawValue)\(ANSI.reset) \(ANSI.underline)\(padded)\(ANSI.reset)"
            return (styled, min(width - 1, prefixW + relCursor))
        }

        let tagStr = col.triage.map { " \($0.rawValue)" } ?? ""
        let tagW = DisplayWidth.width(of: tagStr)
        let titleBudget = max(1, width - prefixW - tagW)
        let rawTitle = col.title.isEmpty ? "untitled" : col.title
        let title = DisplayWidth.truncate(rawTitle, maxWidth: titleBudget)
        let titleW = DisplayWidth.width(of: title)
        let padCount = max(0, width - prefixW - titleW - tagW)
        let pad = String(repeating: " ", count: padCount)
        let tagPart = col.triage.map { " \($0.ansiColor)\($0.rawValue)\(ANSI.reset)" } ?? ""

        if isHeaderSelected {
            // Grammar: tight state-colored SGR 7 reverse tag ONLY on focused title (never padded across full width!)
            let styled = "\(ANSI.bold)\(col.stem.ansiColor)\(col.stem.rawValue)\(ANSI.reset) \(col.stem.ansiSelected)\(title)\(ANSI.reset)\(tagPart)\(pad)"
            return (styled, nil)
        } else if isFocusedColumn {
            let styled = "\(col.stem.ansiColor)\(col.stem.rawValue)\(ANSI.reset) \(ANSI.activeTab)\(title)\(ANSI.reset)\(tagPart)\(pad)"
            return (styled, nil)
        } else {
            let styled = "\(col.stem.ansiColor)\(col.stem.rawValue)\(ANSI.reset) \(ANSI.dim)\(title)\(ANSI.reset)\(tagPart)\(pad)"
            return (styled, nil)
        }
    }

    private func renderColumnLines(
        colIndex: Int,
        width: Int,
        isFocusedColumn: Bool,
        includeHeader: Bool
    ) -> (lines: [StyledLine], selectedRange: Range<Int>?, cursorLocal: (line: Int, col: Int)?) {
        let visRows = engine.visibleRows(for: colIndex)
        var lines: [StyledLine] = []
        var selectedRange: Range<Int>? = nil
        var cursorLocal: (line: Int, col: Int)? = nil

        let isEditMode: Bool = {
            if case .edit = engine.mode { return true }
            return false
        }()

        // Optional header row (used in narrow / zoomed single-column layout)
        if includeHeader {
            let hdrStart = lines.count
            let isSelected = isFocusedColumn && engine.selection.entryIndex == nil
            let hdr = renderWideColumnHeader(colIndex: colIndex, width: width, isFocusedColumn: isFocusedColumn)
            lines.append(StyledLine(content: hdr.content))
            if isSelected {
                selectedRange = hdrStart..<lines.count
                if let cCol = hdr.cursorCol {
                    cursorLocal = (hdrStart, cCol)
                }
            }
        }

        if visRows.count <= 1 {
            let hint = DisplayWidth.padRight(
                DisplayWidth.truncate("  press o to add item · a inbox", maxWidth: width),
                to: width
            )
            lines.append(StyledLine(content: "\(ANSI.dim)\(hint)\(ANSI.reset)"))
            return (lines, selectedRange, cursorLocal)
        }

        for row in visRows.dropFirst() {
            guard let eIdx = row.entryIndex, let bullet = row.item else { continue }
            let isSelected = isFocusedColumn && engine.selection.entryIndex == eIdx
            let isEditingRow = isSelected && isEditMode
            let isNarrow = cols <= TUIGrammar.narrowBreakpoint

            let rowStart = lines.count
            let cappedIndent = min(bullet.indent, max(0, (width - 12) / 2))
            // Grammar Row Anatomy: Col 0 = physical stem (or indent), Col 1 = breathing space, Col 2+ = content
            let prefixW = cappedIndent * 2 + 2
            let rightReserve = (isNarrow && isSelected && !isEditingRow) ? 2 : 0
            let textW = max(6, width - prefixW - rightReserve)

            let foldBadgePlain = row.isFolded ? " ▸ \(row.hiddenDescendantCount)" : ""
            let foldBadgeW = DisplayWidth.width(of: foldBadgePlain)

            let chars = isEditingRow ? editChars : Array(bullet.text)
            let wrapped = DisplayWidth.wrapChars(chars, maxWidth: textW)

            if isEditingRow {
                var found = false
                for (segIdx, seg) in wrapped.enumerated() {
                    let isLast = (segIdx == wrapped.count - 1)
                    if editCursor >= seg.startCharIndex && (editCursor < seg.endCharIndex || (isLast && editCursor <= seg.endCharIndex)) {
                        let beforeCursor = String(chars[seg.startCharIndex..<editCursor])
                        let cOff = DisplayWidth.width(of: beforeCursor)
                        cursorLocal = (rowStart + segIdx, min(width - 1, prefixW + cOff))
                        found = true
                        break
                    }
                }
                if !found, let lastSeg = wrapped.last {
                    cursorLocal = (rowStart + wrapped.count - 1, min(width - 1, prefixW + lastSeg.width))
                }
            }

            let effectiveStem = bullet.stem
            let isQuiet = (effectiveStem == .done || effectiveStem == .idle)

            for (segIdx, seg) in wrapped.enumerated() {
                let isFirst = (segIdx == 0)
                let isLast = (segIdx == wrapped.count - 1)

                var lineText = seg.text
                var lineTextW = seg.width
                var appendFold = false
                if isLast && row.isFolded && !isEditingRow {
                    if lineTextW + foldBadgeW <= textW {
                        appendFold = true
                    } else if textW > foldBadgeW + 2 {
                        lineText = DisplayWidth.truncate(lineText, maxWidth: textW - foldBadgeW)
                        lineTextW = DisplayWidth.width(of: lineText)
                        appendFold = true
                    }
                }

                let padCount = max(0, textW - lineTextW - (appendFold ? foldBadgeW : 0))
                let pad = String(repeating: " ", count: padCount)
                let indentStyled = String(repeating: "\(ANSI.dim)\(TUIGrammar.vrule) \(ANSI.reset)", count: cappedIndent)

                // Col 0 physical stem: tight state-colored SGR 7 reverse on focused stem only (never full-width bar!)
                let stemStyled: String
                if isFirst {
                    if isEditingRow {
                        stemStyled = "\(ANSI.bold)\(ANSI.blue)▎\(ANSI.reset) "
                    } else if isSelected {
                        let glyph = effectiveStem?.rawValue ?? "·"
                        let rev = effectiveStem?.ansiSelected ?? ANSI.reverse
                        stemStyled = "\(rev)\(glyph)\(ANSI.reset) "
                    } else if let st = effectiveStem {
                        let bld = (st == .error || st == .blocked) ? ANSI.bold : ""
                        stemStyled = "\(bld)\(st.ansiColor)\(st.rawValue)\(ANSI.reset) "
                    } else {
                        stemStyled = "\(ANSI.dim)·\(ANSI.reset) "
                    }
                } else {
                    stemStyled = "  "
                }

                let bodyStyled: String
                if isEditingRow {
                    bodyStyled = "\(ANSI.underline)\(lineText)\(ANSI.reset)"
                } else if isSelected {
                    bodyStyled = "\(ANSI.bold)\(lineText)\(ANSI.reset)"
                } else if isQuiet {
                    bodyStyled = "\(ANSI.dim)\(lineText)\(ANSI.reset)"
                } else {
                    bodyStyled = lineText
                }

                let foldStyled = appendFold ? "\(ANSI.dim)\(foldBadgePlain)\(ANSI.reset)" : ""
                let rightEdge: String
                if rightReserve > 0 {
                    if isFirst {
                        let accent = effectiveStem?.ansiColor ?? ANSI.accent
                        rightEdge = " \(ANSI.bold)\(accent)\(TUIGrammar.drillIndicator)\(ANSI.reset)"
                    } else {
                        rightEdge = "  "
                    }
                } else {
                    rightEdge = ""
                }

                lines.append(StyledLine(content: "\(indentStyled)\(stemStyled)\(bodyStyled)\(foldStyled)\(pad)\(rightEdge)"))
            }

            if isSelected {
                selectedRange = rowStart..<lines.count
            }
        }

        return (lines, selectedRange, cursorLocal)
    }

    private func renderHelpOverlay(startRow: Int, endRow: Int) -> String {
        guard endRow >= startRow else { return "" }
        var out = ""
        let narrow = cols < 76
        let navKeys: [(String, String)] = [
            ("h / l", "switch thread"),
            ("j / k", "move row"),
            ("H / L / J / K", "move subtree"),
            ("< / >", "promote / demote"),
            ("tab / space", "fold / unfold"),
            ("z", "toggle zoom"),
            ("/  and  :", "filter / command"),
            ("q", "quit")
        ]
        let editKeys: [(String, String)] = [
            ("i / enter", "edit focused"),
            ("o / O", "new sibling below / above"),
            ("a / n", "inbox capture / new thread"),
            ("s / S", "cycle stem / clear stem"),
            ("1 / 2 / 3", "toggle →team / →keep / →drop"),
            ("dd / ctrl-d", "delete subtree or thread"),
            ("u / ctrl-r", "undo / redo"),
            ("y", "copy markdown (osc 52)")
        ]

        // Clear overlay area first
        for r in startRow...endRow {
            out += ANSI.moveTo(row: r, col: 1) + ANSI.clearEOL
        }

        let titleLeft = narrow ? "keybinds" : "keybinds   thunk tui"
        let titleRight = "? or esc close"
        let tGap = max(1, cols - DisplayWidth.width(of: titleLeft) - DisplayWidth.width(of: titleRight))
        out += ANSI.moveTo(row: startRow, col: 1) + "\(ANSI.bold)\(titleLeft)\(ANSI.reset)" + String(repeating: " ", count: tGap) + "\(ANSI.dim)\(titleRight)\(ANSI.reset)"
        if startRow + 1 <= endRow {
            out += ANSI.moveTo(row: startRow + 1, col: 1) + "\(ANSI.dim)\(String(repeating: String(TUIGrammar.hairline), count: cols))\(ANSI.reset)"
        }

        let contentStart = startRow + 2
        let legendRow = endRow
        let legendRuleRow = endRow - 1

        if !narrow {
            let splitCol = min(cols / 2, 44)
            if contentStart <= legendRuleRow - 1 {
                out += ANSI.moveTo(row: contentStart, col: 1) + "\(ANSI.bold)navigation & spatial\(ANSI.reset)"
                out += ANSI.moveTo(row: contentStart, col: splitCol) + "\(ANSI.dim)\(TUIGrammar.vrule)\(ANSI.reset)  \(ANSI.bold)editing & actions\(ANSI.reset)"
            }
            for i in 0..<max(navKeys.count, editKeys.count) {
                let r = contentStart + 1 + i
                if r >= legendRuleRow { break }
                if i < navKeys.count {
                    let k = DisplayWidth.padRight(navKeys[i].0, to: 15)
                    let d = DisplayWidth.truncate(navKeys[i].1, maxWidth: max(6, splitCol - 18))
                    out += ANSI.moveTo(row: r, col: 1) + "\(ANSI.accent)\(k)\(ANSI.reset)\(d)"
                }
                out += ANSI.moveTo(row: r, col: splitCol) + "\(ANSI.dim)\(TUIGrammar.vrule)\(ANSI.reset)"
                if i < editKeys.count {
                    let k = DisplayWidth.padRight(editKeys[i].0, to: 13)
                    let d = DisplayWidth.truncate(editKeys[i].1, maxWidth: max(6, cols - splitCol - 16))
                    out += ANSI.moveTo(row: r, col: splitCol + 3) + "\(ANSI.accent)\(k)\(ANSI.reset)\(d)"
                }
            }
        } else {
            var r = contentStart
            for (k, d) in navKeys + editKeys {
                if r >= legendRuleRow { break }
                let kp = DisplayWidth.padRight(k, to: 14)
                let dp = DisplayWidth.truncate(d, maxWidth: max(6, cols - 15))
                out += ANSI.moveTo(row: r, col: 1) + "\(ANSI.accent)\(kp)\(ANSI.reset)\(dp)"
                r += 1
            }
        }

        if legendRuleRow > contentStart {
            out += ANSI.moveTo(row: legendRuleRow, col: 1) + "\(ANSI.dim)\(String(repeating: String(TUIGrammar.hairline), count: cols))\(ANSI.reset)"
        }
        if legendRow > contentStart {
            let legendItems = StatusSignal.canonicalOrder.map { sig -> String in
                let lbl = narrow ? "\(sig.tuiStem) \(sig.key)" : "\(sig.tuiStem) \(sig.key) (\(sig.tuiBar))"
                let col = sig == .idle ? ANSI.dim : sig.ansiForegroundSGR
                return "\(col)\(lbl)\(ANSI.reset)"
            }
            let sep = narrow ? "  " : "   "
            out += ANSI.moveTo(row: legendRow, col: 1) + legendItems.joined(separator: sep)
        }

        return out
    }

    private func adjustScrollTop(
        colIndex: Int,
        lines: [StyledLine],
        selectedLineRange: Range<Int>?,
        cursorLine: Int?,
        viewportHeight: Int
    ) -> Int {
        var top = colScrollTop[colIndex] ?? 0
        let maxTop = max(0, lines.count - viewportHeight)
        top = max(0, min(top, maxTop))

        if let cLine = cursorLine {
            if cLine < top {
                top = cLine
            } else if cLine >= top + viewportHeight {
                top = cLine - viewportHeight + 1
            }
        } else if let range = selectedLineRange {
            if range.lowerBound < top {
                top = range.lowerBound
            } else if range.upperBound > top + viewportHeight {
                top = max(0, range.upperBound - viewportHeight)
            }
        }

        top = max(0, min(top, maxTop))
        colScrollTop[colIndex] = top
        return top
    }

    private func renderBottomBar() -> (content: String, cursorCol: Int?) {
        let isNarrow = cols <= TUIGrammar.narrowBreakpoint

        if helpOpen {
            let txt = DisplayWidth.truncate("press ? or esc to return", maxWidth: cols)
            return ("\(ANSI.dim)\(txt)\(ANSI.reset)", nil)
        }

        switch engine.mode {
        case .filter:
            let prefix = "/"
            let prefixW = 1
            let query = String(barChars)
            let matchCount = engine.visibleColumnIndices().count
            let rightHint = isNarrow ? " \(matchCount)" : "  ↵ apply   esc clear"
            let rightW = DisplayWidth.width(of: rightHint)
            let budget = max(6, cols - prefixW - rightW)
            let clipped = DisplayWidth.truncate(query, maxWidth: budget, ellipsis: "")
            let cursorOffset = DisplayWidth.width(of: String(barChars[0..<barCursor]))
            let gap = max(0, cols - prefixW - DisplayWidth.width(of: clipped) - rightW)
            let content = "\(ANSI.bold)\(ANSI.accent)\(prefix)\(ANSI.reset)\(clipped)\(String(repeating: " ", count: gap))\(ANSI.dim)\(rightHint)\(ANSI.reset)"
            return (content, min(cols - 1, prefixW + min(budget, cursorOffset)))

        case .command:
            let prefix = ":"
            let prefixW = 1
            let cmd = String(barChars)
            let rightHint = cols >= 64 ? "  week [prev|next|YYYY-Www] · carry · reload · q" : (cols >= 44 ? "  week · carry · reload · q" : "")
            let rightW = DisplayWidth.width(of: rightHint)
            let budget = max(6, cols - prefixW - rightW)
            let clipped = DisplayWidth.truncate(cmd, maxWidth: budget, ellipsis: "")
            let cursorOffset = DisplayWidth.width(of: String(barChars[0..<barCursor]))
            let gap = max(0, cols - prefixW - DisplayWidth.width(of: clipped) - rightW)
            let content = "\(ANSI.bold)\(ANSI.accent)\(prefix)\(ANSI.reset)\(clipped)\(String(repeating: " ", count: gap))\(ANSI.dim)\(rightHint)\(ANSI.reset)"
            return (content, min(cols - 1, prefixW + min(budget, cursorOffset)))

        case .edit:
            let leftPlain = oneShotCapture
                ? "[↵] save & exit   [esc] done"
                : (isNarrow ? "[↵] next  [esc] done" : "[↵] commit+next   [esc] done   [tab] indent")
            let rightPlain = oneShotCapture ? "capture" : "edit"
            let rightW = DisplayWidth.width(of: rightPlain)
            let leftClipped = DisplayWidth.truncate(leftPlain, maxWidth: max(6, cols - rightW - 2))
            let gap = max(1, cols - DisplayWidth.width(of: leftClipped) - rightW)
            let content = "\(ANSI.dim)\(leftClipped)\(ANSI.reset)" + String(repeating: " ", count: gap) + "\(ANSI.bold)\(ANSI.blue)\(rightPlain)\(ANSI.reset)"
            return (content, nil)

        case .nav:
            if engine.pendingDeleteKey {
                let prompt = DisplayWidth.truncate("press d again to delete · esc cancel", maxWidth: max(6, cols - 2))
                return ("\(ANSI.bold)\(ANSI.red)┆\(ANSI.reset) \(ANSI.bold)\(prompt)\(ANSI.reset)", nil)
            }
            if let status = statusText {
                let rightPlain = "? keys"
                let rightW = DisplayWidth.width(of: rightPlain)
                let msg = DisplayWidth.truncate(status, maxWidth: max(6, cols - rightW - 4))
                let gap = max(1, cols - 2 - DisplayWidth.width(of: msg) - rightW)
                let content = "\(ANSI.accent)•\(ANSI.reset) \(msg)" + String(repeating: " ", count: gap) + "\(ANSI.dim)\(rightPlain)\(ANSI.reset)"
                return (content, nil)
            }
            if !engine.filterQuery.isEmpty {
                let left = DisplayWidth.truncate("/\(engine.filterQuery)", maxWidth: max(6, cols - 14))
                let right = "esc clear"
                let gap = max(1, cols - DisplayWidth.width(of: left) - DisplayWidth.width(of: right))
                return ("\(ANSI.accent)\(left)\(ANSI.reset)" + String(repeating: " ", count: gap) + "\(ANSI.dim)\(right)\(ANSI.reset)", nil)
            }

            // Calm 2-part footer (spec/tui-grammar.md): 1-2 contextual actions left · global escapes right
            let rightPlain = isNarrow ? ": cmd  ? keys" : "/ filter   : cmd   ? keys"
            let rightW = DisplayWidth.width(of: rightPlain)
            let leftBudget = max(0, cols - rightW - 2)

            let actions: [(key: String, label: String, primary: Bool)] = isNarrow
                ? [("[i]", "edit", true), ("[a]", "inbox", false)]
                : [("[i]", "edit", true), ("[o]", "item", false), ("[a]", "inbox", false), ("[s]", "stem", false)]

            var leftStyled = ""
            var leftW = 0
            for (idx, act) in actions.enumerated() {
                let sep = idx > 0 ? (isNarrow ? "  " : "   ") : ""
                let segW = DisplayWidth.width(of: sep) + DisplayWidth.width(of: act.key) + 1 + DisplayWidth.width(of: act.label)
                if leftW + segW > leftBudget { break }
                leftStyled += sep
                if act.primary {
                    leftStyled += "\(ANSI.accent)\(ANSI.bold)\(act.key)\(ANSI.reset) \(act.label)"
                } else {
                    leftStyled += "\(ANSI.dim)\(act.key) \(act.label)\(ANSI.reset)"
                }
                leftW += segW
            }

            let gap = max(1, cols - leftW - rightW)
            let content = leftStyled + String(repeating: " ", count: gap) + "\(ANSI.dim)\(rightPlain)\(ANSI.reset)"
            return (content, nil)
        }
    }
}

func runTUIMain(_ args: [String], startInCapture: Bool) -> Int32 {
    let opts = parseCLIOptions(args)
    if let err = opts.error {
        fputs("thunk: \(err)\n", stderr)
        return 1
    }
    let weekId = opts.weekId ?? WeekHelper.weekId()
    let tui = ThunkTUI(weekId: weekId, startInCapture: startInCapture)
    return tui.run()
}

// MARK: - TUI / CLI Self-Tests (Strictly In-Memory)

func runTUISelfTests() -> [String] {
    var failures: [String] = []
    func check(_ cond: Bool, _ msg: String) {
        if !cond { failures.append("FAIL [tui]: \(msg)") }
    }

    let sample = """
    # 2026-W48

    ## ◦ Inbox
    - 14:15 ask dana about flaky ci on arm64 runner

    ## ╵ Swarm Envelope →keep
    - Host daemon owns keys and WAL
      - ◦ Shared Linux microVM keeps 4–6 workers
      - ┃ Verify OAuth CLI base-URL override
    - • Banned free-form peer chat

    ## ┃ Q1 Planning →team
    - ┆ Confirm budget cutoff date
    """
    let doc = ThunkDocument.parse(sample, weekId: "2026-W48")

    // 1. JSON output validity & structure
    let jsonStr = formatCLIList(document: doc, filePath: "/tmp/2026-W48.md", foldedKeys: [], options: CLIOptions(json: true))
    check(!jsonStr.contains("\u{1B}["), "ls --json must contain zero ANSI escapes")
    if let data = jsonStr.data(using: .utf8),
       let parsed = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
       let threads = parsed["threads"] as? [[String: Any]] {
        check(parsed["week"] as? String == "2026-W48", "JSON week field matches")
        check(threads.count == 3, "JSON contains 3 threads, got \(threads.count)")
    } else {
        check(false, "ls --json produced invalid JSON")
    }

    // 2. --state and --tag filters
    let blockedPlain = formatCLIList(document: doc, filePath: "/tmp/2026-W48.md", foldedKeys: [], options: CLIOptions(plain: true, stateFilter: .blocked))
    check(!blockedPlain.contains("\u{1B}["), "ls --plain must contain zero ANSI escapes")
    check(blockedPlain.contains("Verify OAuth CLI"), "ls --state blocked includes blocked item")
    check(blockedPlain.contains("Q1 Planning"), "ls --state blocked includes blocked thread")
    check(!blockedPlain.contains("ask dana"), "ls --state blocked excludes non-blocked inbox")

    let keepPlain = formatCLIList(document: doc, filePath: "/tmp/2026-W48.md", foldedKeys: [], options: CLIOptions(plain: true, tagFilter: .keep))
    check(keepPlain.contains("Swarm Envelope"), "ls --tag keep includes →keep thread")
    check(!keepPlain.contains("Q1 Planning"), "ls --tag keep excludes →team thread")

    // 3. `thunk up` ANSI-16 discipline (ZERO 24-bit RGB escapes) + TUIGrammar ledger
    let upNarrow = formatCLIUp(document: doc, foldedKeys: [], cols: 54, useColor: true)
    check(!upNarrow.contains("\u{1B}[38;2;"), "up must NEVER emit 24-bit foreground RGB escapes") // dg-audit-ignore-line
    check(!upNarrow.contains("\u{1B}[48;2;"), "up must NEVER emit 24-bit background RGB escapes") // dg-audit-ignore-line
    check(upNarrow.contains("thunk"), "up header contains lowercase thunk")
    check(upNarrow.contains("2026-w48"), "up header uses lowercase week chrome")
    check(upNarrow.contains(ANSI.blue), "up uses ANSI-16 blue for working stem")
    check(upNarrow.contains(ANSI.yellow), "up uses ANSI-16 yellow for blocked stem")
    check(upNarrow.contains("╍") && upNarrow.contains("━"), "up renders TUIGrammar proportional ledger bar")

    let segs = TUIGrammar.ledgerSegments(counts: [.error: 1, .blocked(nil): 2, .working: 1, .done: 1], width: 20)
    check(segs.count == 4 && segs[0].signal == .error && segs.reduce(0) { $0 + $1.width } + 3 == 20, "TUIGrammar.ledgerSegments fills exact width with 1-cell gaps")

    // 4. UTF-8 display width & word wrapping
    check(DisplayWidth.width(of: "◦ Swarm →keep") == 13, "Stem & arrow display width is 1 each")
    let wrapped = DisplayWidth.wrap("alpha beta gamma delta epsilon", maxWidth: 12)
    check(wrapped.count >= 3, "Word wrap splits long string into multiple lines")
    check(wrapped.allSatisfy { $0.width <= 12 }, "Every wrapped segment respects maxWidth")

    // 5. Paste sanitization (strips ESC/C0, converts tabs to spaces)
    let dirtyPaste = "hello\u{1B}[31m\t\u{07}world\r\nnext"
    check(sanitizePastedText(dirtyPaste, allowNewlines: true) == "hello[31m  world\nnext", "Paste sanitization strips ESC/C0 and converts tabs")
    check(sanitizePastedText(dirtyPaste, allowNewlines: false) == "hello[31m  world next", "Header paste collapses newlines")

    // 6. InputReader pipe tests (Alt-d swallowed, arrows & bracketed paste parsed cleanly)
    var fds: [Int32] = [0, 0]
    if pipe(&fds) == 0 {
        let reader = InputReader(fd: fds[0])
        let seq = "\u{1B}d\u{1B}[A\u{1B}[200~hi\u{07}there\u{1B}[201~q"
        writeStringFD(fds[1], seq)
        close(fds[1])
        let e1 = reader.nextEvent(timeoutMs: 100)
        let e2 = reader.nextEvent(timeoutMs: 100)
        let e3 = reader.nextEvent(timeoutMs: 100)
        let e4 = reader.nextEvent(timeoutMs: 100)
        close(fds[0])
        check(e1 == .timeout, "Alt-d must be swallowed as ignored event, got \(e1)")
        check(e2 == .up, "CSI A parses as .up, got \(e2)")
        check(e3 == .paste("hi\u{07}there"), "Bracketed paste captures payload cleanly, got \(e3)")
        check(e4 == .char("q"), "Trailing char after paste parses cleanly, got \(e4)")
    } else {
        check(false, "Failed to open pipe for InputReader test")
    }

    return failures
}
