# thunk

A zero-dependency native macOS & terminal scratchpad for unevaluated thoughts — the volatile working memory that sits underneath your team tracker, built in Swift/AppKit + pure POSIX termios over plain weekly Markdown files (`~/notes/scratch/YYYY-Www.md`), with colors, typography, and 5-state status signals driven directly by vendored [`tokens.swift`](tokens.swift) from [`1zeroone0/design`](https://github.com/1zeroone0/design).

Each `##` heading is a ceramic column holding a collapsible outline tree; `inbox` stays pinned at column 0 for instant text or voice dictation, and every Monday opens a fresh file cleanly. Built on the **Studio Mineral** ceramic grammar and closed 5-state physical stems (`error` → `blocked` → `working` → `done` → `idle`) — shown across **Dusk**, **Day**, and **Blue Hour** (press `t` or click the phase chip to rotate):

<img src="assets/thunk-dusk.png" width="880" alt="thunk in Dusk: warm obsidian ceramic slabs, drawn physical 5-state stems, recessed wells, and focused thread elevation.">

<img src="assets/thunk-day.png" width="880" alt="thunk in Day (light ground): warm parchment ceramic surfaces with deep mineral status stems and recessed wells.">

<img src="assets/thunk-bluehour.png" width="880" alt="thunk in Blue Hour: deep mineral slate-blue ceramic surfaces with drawn physical 5-state stems.">

---

## Install (macOS + Xcode Command Line Tools)

```sh
git clone https://github.com/1zeroone0/thunk.git
cd thunk
./install.sh
```

`install.sh` compiles `~/.local/bin/thunk` with `swiftc -O`, runs `--self-test`, and installs + starts the `dev.roone.thunk` LaunchAgent (`thunk --daemon`).

## Terminal & Rex Mobile Modes

The same binary also runs directly in any terminal — including narrow ~54-column Rex mobile sessions — sharing 100% of the weekly Markdown model and fold state with zero external dependencies, using strictly host-respecting ANSI-16 output (no 24-bit RGB escapes or hardcoded cell backgrounds):

| Command | Mode |
|---|---|
| `thunk` / `thunk top [--week YYYY-Www]` | Full-screen alt-screen interactive TUI (single-column + thread tab strip `< 96` cols; multi-column board `>= 96` cols). Falls back to `ls --plain` when piped. |
| `thunk capture [text...]` / `thunk -c` | Non-interactive quick-append to `Inbox` when given text or piped stdin (`thunk capture buy oat milk`); with no text, opens a one-shot interactive capture TUI that saves and exits on `Enter`. |
| `thunk up [--week YYYY-Www]` | Compact inline ANSI-16 overview printed straight to scrollback for a 1-second glance. |
| `thunk ls --json [--state ...] [--tag ...] [--week YYYY-Www]` | Structured JSON output for scripts and coding agents. |
| `thunk ls --plain [--state ...] [--tag ...] [--week YYYY-Www]` | Clean plain-text Markdown output (zero ANSI escapes). |

TUI mode never acquires the GUI daemon's instance lock: writes flush atomically (and read-only exits never clobber concurrent GUI edits), external changes reload automatically, and mouse capture stays off so native Rex mobile touch scroll and text selection work unhindered. Supports bracketed paste (sanitized), UTF-8 word wrapping, and full keyboard parity (`hjkl`, `HJKL`, `>/<`, `Tab`/`Space`, `o`/`O`/`a`/`n`/`i`, `s`/`S`, `1`/`2`/`3`, `dd`/`Ctrl-d`, `u`/`Ctrl-r`, `z`, `/`, `:`, `?`, `q`).

## AeroSpace bindings

Add to `~/.config/aerospace/aerospace.toml`:

```toml
alt-n = 'exec-and-forget notifyutil -p dev.roone.thunk.toggle'
alt-shift-n = 'exec-and-forget notifyutil -p dev.roone.thunk.capture'
alt-shift-p = 'exec-and-forget notifyutil -p dev.roone.thunk.palette'

[[on-window-detected]]
if.app-name-regex-substring = 'thunk'
run = 'layout floating'
```

Reload AeroSpace (`Option-Shift-;` then `Esc`).

## Keys

| Action | Key |
|---|---|
| Toggle board (NAV) | `Option-n` |
| Quick capture into `inbox` (EDIT / dictation) | `Option-Shift-n` |
| Command palette | `Option-Shift-p` or `:` |
| Rotate theme phase (`Dusk` → `Day` → `Blue hour`) | `t` (or click phase chip / `:phase`) |
| Move focus across columns / rows | `h/l` · `j/k` (or arrows) |
| Move subtree across columns / up-down | `H/L` · `J/K` |
| Promote / demote subtree | `<` / `>` |
| Fold / unfold subtree | `Tab` or `Space` |
| New sibling below / above / inbox / thread | `o` / `O` / `a` / `n` |
| Edit focused row or column header | `Enter` or `i` |
| Cycle physical stem (`◦ ╵ ┃ ┆ •`) | `s` (`S` clears item stem) |
| Toggle triage tag (`→team` / `→keep` / `→drop`) | `1` / `2` / `3` |
| Delete subtree or column | `Shift-Backspace` / `Cmd-Backspace` / `dd` |
| Undo / redo | `u` (`Cmd-z`) / `U` (`Ctrl-r` / `Cmd-Shift-z`) |
| Copy subtree or thread as Markdown | `y` (`Cmd-c`) |
| Focus zoom | `z` |
| Live filter | `/` |
| Unwind (`EDIT → NAV → filter → zoom → hide`) | `Esc` |

## Persistence

- **Notes:** `~/notes/scratch/YYYY-Www.md` (plain UTF-8 Markdown, 250 ms debounced atomic writes, live external reload for Neovim and coding agents).
- **UI state (folds + active phase):** `~/.local/state/thunk.json`.

## License

[MIT](LICENSE)
