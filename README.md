# Lancet

**A small, sharp code editor written from scratch in [Blood](https://blood-lang.org).**

It opens a 1 GB log in a quarter of a second and holds it in 51 MB of memory.
No Electron, no web view. One 4.8 MB file.

![Lancet with four cursors in its own source code](docs/lancet.png)

> [!WARNING]
> Lancet is a first version, and Blood itself is pre-alpha. Keep backups of files you care about.

## Benchmarks

| | Lancet | Zed 1.33 | VS Code 1.136 |
|---|---:|---:|---:|
| 1 GB log: window on screen | **0.18 s** | 1.1 s | 0.27 s |
| 1 GB log: finished loading | **0.24 s** | 23.5 s | 3.1 s |
| 1 GB log: processor time spent | **0.13 s** | 27 s | 8.3 s |
| 1 GB log: memory | **51 MB** | 3,134 MB | 2,145 MB |
| 33 KB file: window on screen | **0.15 s** | 0.25 s | 0.29 s |
| 33 KB file: memory | **53 MB** | 131 MB | 990 MB |

Apple M5 Pro, 24 GB, macOS 27.2, file already in the system cache, clean profiles without extensions, one to four runs
each. The machine matters: with a simulator and a game engine running next to it, Lancet took 0.5 to 4.5 s to open the
same log.

**"Finished loading" is not "text on screen".** It is the moment the app stops working hard: under 8% of one core for a
second. Zed shows the start of the file long before that, after roughly three seconds, and keeps loading behind it. By
the same rule Lancet is done at 0.18 s; the table has the later moment when its first frame with text is drawn.

Memory is the footprint macOS reports for the whole process tree, three seconds after the app settles. The numbers come
from an earlier log of the same size with 8.6 million lines; the generator below writes 8.0 million.

The table was measured on the first version. The current build was compared with it side by side on the same log: it
opens just as fast (0.18 s) and uses the same memory. That day both used 70 MB, because the footprint also depends on
the window. A language server is a separate program and adds its own memory: a small Blood file with Blood's server
running takes 292 MB in total.

Run it yourself:

```sh
python3 compare/make_log.py /tmp/big.log
swiftc -O compare/launch.swift -o launch
./launch lancet 30 ./lancet /tmp/big.log
./launch zed 60 /Applications/Zed.app/Contents/MacOS/zed --user-data-dir /tmp/zed-data /tmp/big.log
```

## What it does

- **Huge files.** Edit, undo, search and save a gigabyte. Typing stays at the display's 120 Hz.
- **Many cursors.** `⌘D` picks the next match, `⌥`-click adds a cursor, one undo takes it all back.
- **Language servers.** Problems, completion, hover, go to definition, references, rename, symbols and formatting, as far
  as the server supports them. Without one, completion offers words from the file.
- **Find and replace** in the whole file, with results while you type. Regular expressions work too, `$1` included.
- **Search in files** with `⌘⇧F`.
- **Terminal** in a panel below the text: your own shell, colors, mouse, full-screen programs such as vim.
- **Git.** The branch in the status bar, and marks next to lines you added, changed or removed.
- **Word wrap** with `⌥Z`.
- **Picks up where you left off.** Folder, tabs, theme and font size come back after a restart.
- **Your VS Code setup.** Reads the themes you have installed and your `keybindings.json`.
- **Files and commands.** Folder tree, tabs, `⌘P` for files, `⌘⇧P` for commands.
- **Shortcuts work in a Russian layout** without switching.

![Searching a 1 GB log](docs/big-file.png)

![The terminal below a file with changes](docs/terminal.png)

## Shortcuts

| | |
|---|---|
| Complete | `⌃Space` |
| Describe what's under the caret | `⌘⇧I`, or rest the mouse on it |
| Definition, back | `F12`, `⌃-` |
| References | `⇧F12` |
| Rename | `F2` |
| Symbols in the file | `⌘R` |
| Next, previous problem | `F8`, `⇧F8` |
| Format | `⇧⌥F` |
| Regular expressions in find | `⌥⌘R` |
| Terminal | ``⌃` `` |

Everything else is in `⌘⇧P`, and `keybindings.json` can change it.

## Language servers

Lancet starts a server when you open a file it knows and the server is installed. It looks for:

| Language | Server |
|---|---|
| Blood | `blood lsp` (no completion or rename yet) |
| Go | `gopls` |
| C, C++, Objective-C | `clangd` |
| Rust | `rust-analyzer` |
| Swift | `sourcekit-lsp` |
| TypeScript, JavaScript | `typescript-language-server` |
| Python | `basedpyright`, `pyright` or `pylsp` |
| Zig | `zls` |
| Lua | `lua-language-server` |

The Blood, Go and C servers have been tried with Lancet; the rest follow the same protocol but haven't been.

A server may run code from the project you open, the same as in other editors. Open only folders you trust.

## What it doesn't do yet

No staging, commits or blame, one terminal at a time, no debugger, no extensions. macOS on Apple Silicon only.

## Build

You need [Blood](https://github.com/anomalyco/blood#get-started) 0.0.23.

```sh
git clone https://github.com/blazee5/lancet && cd lancet
blood build lancet.main -o lancet
./lancet .
```

## How it works

The file is mapped into memory and never copied. Edits live in a [piece table](text.blood): a list of slices that point
either at the original bytes or at the text you typed. Undo swaps slices back. An index with one entry per 8 KB finds
any line without scanning the file. Only the lines on screen are highlighted and drawn.

About 6,900 lines of Blood, tests included. Run them with `blood test`.

## License

[MIT](LICENSE)
