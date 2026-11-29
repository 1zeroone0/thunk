# thunk

A zero-dependency native macOS scratchpad for unevaluated thoughts—the volatile working memory that sits underneath your team tracker.

Each ISO week is one plain Markdown file (`~/notes/scratch/YYYY-Www.md`). Every `##` heading is a column holding a collapsible outline tree. `inbox` sits at column 0 for zero-friction text or voice dictation; everything else gets reshaped, folded, carried across columns, or left behind cleanly when Monday rolls over.

## Install (macOS + Xcode Command Line Tools)

```sh
git clone https://github.com/1zeroone0/thunk.git
cd thunk
./install.sh
```

`install.sh` compiles `~/.local/bin/thunk` with `swiftc -O`, runs `--self-test`, and installs + starts the `dev.roone.thunk` LaunchAgent.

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
- **Fold state:** `~/.local/state/thunk.json`.
