# Lancet

**A small, sharp code editor written from scratch in [Blood](https://blood-lang.org).**

It opens a 1 GB log in a quarter of a second and holds it in 51 MB of memory.
No Electron, no web view. One 2.5 MB file.

![Lancet with four cursors in its own source code](docs/lancet.png)

> [!WARNING]
> Lancet is a first version, and Blood itself is pre-alpha. Keep backups of files you care about.

## Benchmarks

| | Lancet | Zed 1.33 | VS Code 1.136 |
|---|---:|---:|---:|
| Open a 1 GB log | **0.24 s** | 23.5 s | 3.1 s |
| Memory with that log open | **51 MB** | 3,134 MB | 2,145 MB |
| Window on screen, 33 KB file | **0.15 s** | 0.25 s | 0.29 s |
| Memory, 33 KB file | **53 MB** | 131 MB | 990 MB |

Apple M5 Pro, 24 GB, macOS 27.2, file already in the system cache, clean profiles without extensions.

**What "open" means here.** For Lancet it is the time from launch to the first drawn frame with text. For Zed and
VS Code it is the time until the app stops working hard (under 8% of one core for a second), because their first frame
can't be timed from outside. They may show some text sooner than that.
Memory is the footprint macOS reports for the whole process tree, three seconds after the app settles.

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
- **Find and replace** in the whole file, with results while you type.
- **Your VS Code setup.** Reads the themes you have installed and your `keybindings.json`.
- **Files and commands.** Folder tree, tabs, `⌘P` for files, `⌘⇧P` for commands.
- **Shortcuts work in a Russian layout** without switching.

![Searching a 1 GB log](docs/big-file.png)

## What it doesn't do yet

No language servers, terminal, git, project-wide search, regex search or word wrap. Your theme choice isn't remembered
after a restart. macOS on Apple Silicon only.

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

About 4,000 lines of Blood, tests included. Run them with `blood test`.

## License

[MIT](LICENSE)
