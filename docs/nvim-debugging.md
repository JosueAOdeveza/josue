# Neovim debugging (nvim-dap)

[nvim-dap](../nvim/lua/plugins/dap.lua) debugs Python and JavaScript/TypeScript
(including React) inside Neovim. nvim-dap-ui opens automatically when a session
starts: variables and call stack on the right (40 columns), REPL and program
output in an 8-line bottom tray. The file tree is hidden during the session and
reopens afterwards if it was open, so the code keeps most of the screen. When
the session ends the side panel closes but the bottom tray stays, so `print`
output and tracebacks remain readable, scrolled to the end where the error line
is; `<leader>du` closes it. `:q` on the last code window stops the session and
closes the panels and file tree, so Neovim exits.

When the program stops on an uncaught exception, the exception message and
traceback are also written to the REPL and shown as a notification, because
nvim-dap reports them as a diagnostic, whose text appears only while the cursor
is on that line (or with `gl`). The adapters (`debugpy` and `js-debug-adapter`)
are Mason packages that the editor bootstrap installs on every platform.

## Keymaps

| Key          | Action                                   |
| ------------ | ---------------------------------------- |
| `<F9>`       | Toggle breakpoint                        |
| `<leader>db` | Toggle breakpoint                        |
| `<leader>dB` | Conditional breakpoint                   |
| `<F5>`       | Start / continue (picks a configuration) |
| `<F10>`      | Step over                                |
| `<F11>`      | Step into                                |
| `<F12>`      | Step out                                 |
| `<leader>dc` | Run to cursor                            |
| `<leader>dl` | Rerun last configuration                 |
| `<leader>dx` | Stop                                     |
| `<leader>dr` | Open REPL                                |
| `<leader>du` | Close all debug panels / open them all   |

The function keys also work in insert mode: they leave insert mode first.
`<leader>` mappings work only in normal mode; in insert mode they type text.

## Configurations

- **Python** (nvim-dap-python): launch the current file, with or without
  arguments, plus pytest/Django variants. The program runs with the project's
  interpreter: `$VIRTUAL_ENV`, then `./.venv` or `./venv`, then `python3`.
- **JS/TS (Node)**: launch the current file, or attach to a running Node
  process. TypeScript files run directly on Node versions that strip types
  (22.18+/23.6+); otherwise attach to a process started with `--inspect`.
- **React (Chrome)**: start the dev server first (for example `npm run dev`),
  then choose the Chrome configuration and confirm the URL (default
  `http://localhost:5173`; CRA uses `http://localhost:3000`). Requires Chrome or
  Chromium installed.

A project `.vscode/launch.json` is also read by nvim-dap for the `pwa-node` and
`pwa-chrome` types.
