### 3.2.3

- Cleaning up

### 3.2.2

- Added extensions for getting the [File] or [Directory] from a [String]

## 3.2.1

- Added the FileStructure class

## 3.2.0

- You can now swap `p.` from the `path` package for `FS.`
    - Added `FS.posix`, `FS.windows`, `FS.url`, `FS.context`, `FS.style`, `FS.current` and `FS.extension`
    - `FS.absolute` and `Paths.absolute` take up to 15 parts
- `isAbsolute` is now true for paths like `/a` and `\a` on Windows, and `/a` for web addresses, like in the `path` package
- `basenameWithoutExtension` gives an empty string for just a root, like `/`

## 3.1.0

- `FS` now does everything the `path` package does, so you don't need it any more
    - Added `split`, `relative`, `isWithin`, `equals`, `hash`, `canonicalize`, `isRelative`, `isRootRelative`, `rootPrefix`, `withoutExtension`, `setExtension`, `toUri`, `fromUri`,
      `prettyUri` and `separator`
    - `FS.join` takes up to 16 parts, and `FS.fileExtension` takes a `level` for endings like `.tar.gz`
- Added `Paths`, the same helpers for Windows, Mac/Linux and web address paths on any system. It works on the web too
- Added `PathMap` and `PathSet`, which treat different spellings of a path as the same
- On Windows, `FS.join(r'C:\a', r'\b')` now gives `C:\b` instead of `\b`
- Fixed `FS.move` deleting a file when moved onto itself with `overwrite`
- Fixed `FS.moveTree` deleting everything when moving a folder into itself, and losing links
- `FS.move` can change just the case of a name, and `FS.moveTree` is faster on the same drive
- Fixed `LogFile` saving nothing unless you called `open()`. It opens straight away again; pass `openNow: false` to open it yourself later
- `LogFile.open()` is safe to call twice, and works again after `close()`
- Fixed `FS.find` and `FS.copyTree` cutting off names when used on a drive's root

## 3.0.1

- Add containsAny extension
- `--new-window` / `-n` now opens a separate Windows Terminal window instead of a tab
- Added `CMD.runInNewWindow`

## 3.0.0

- **Breaking:** `ShellCommand` is replaced by `Shell` and a top-level `run()`, now exported from `cmd.dart`
    - Scripts can have many lines, each giving back its own `ProcessResult`; `#` lines are comments
    - A failing line throws a `ShellException` (a `ProcessFailed`) by default; turn it off with `throwOnError: false`
    - `show` is now `verbose`; each command is printed as `$ command` first (`commandVerbose`)
    - Each `Shell` remembers its own folder; `FS.pwd` no longer moves it
- Added `Shell.cd`, `pushd` and `popd`, `environment`, `runSync`, `kill` and `runExecutableArguments`
- Added `shellArgument`, `shellArguments`, `shellJoin` and `shellSplit`

## 2.6.0

- Made CMD.fs and CMD.net into their own standalone FS and Net classes
- Confirm prompt defaults to yes
- CLI `--version` flag prints only what you specify
- Removed empty draw.dart CMD part

## 2.5.0

- Added the `--new-window` / `-n` global flag, which runs the command again in a new terminal tab
- Added `CMD.runInNewTab` and `CMD.openInNewTab`

## 2.4.1

- Bug fixes

## 2.4.0

- Added `--docs`, which writes Markdown docs with explanations and examples for every command, flag, option and argument
- Added `Example` and `Command.examples` for hand-written examples in those docs
- Added `CLI.docsFormat` to pick Markdown or an interactive, Swagger UI-style HTML page for `--docs`
- New examples: `create_app.dart` (a project wizard) and `todo.dart` (a complete CLI app), with GIFs, and a rewritten README
- The help screen and the docs list `--help`, `--verbose`, `--version` and `--docs` under "Global Flags", apart from each command's own flags

## 2.3.2

- Added a multifile picker

## 2.3.1

- Verbose messages only show when in debug mode or with the --verbose flag

## 2.3.0

- Logs now work no matter the platform, even web

## 2.2.0

- Add a library for use in web projects

## 2.1.3

- Made the ProgressBars match

## 2.1.2

- Added more extensions

## 2.1.1

- Bug fixes

## 2.1.0

- Added TUI elements
- New widgets
- Bug fixes

## 2.0.6

- Bug fixes

## 2.0.5

- Bug fixes
- Updated API docs

## 2.0.4

- Improved [TimeFormat]

## 2.0.3

- Bug fixes
- New libraries

## 2.0.2

- Bug fixes

## 2.0.1

- Literally just trying to do everything pub.dev is complaining about

## 2.0.0

- Refactored for `dart doc`
- Optimized Logger
- Made top level Logger functions return what they print
- Removed _LogFile
- Log file now uses a Random Access File
- Can display the μs, ms and s since last log message
- Added [CLEAR] constant that functions like `clear` in PowerShell

## 1.1.0

- Added args that aren't options or flags

## 1.0.3

- Fixed the spinner labels not resetting
- Created CMD to organise top level functions

## 1.0.2

- Changed `about` property of [Command] to `help`

## 1.0.1

- Fixed [README.md] on pub.dev

## 1.0.0

- Initial release

## 0.3.0

- Improved the colours

## 0.2.3

- Added a ton of CLI helpers

## 0.2.2

- Added running terminal commands

## 0.2.1

- Fixed the error message when missing a required option
- dev messages only print with `--verbose` flag

## 0.2.0

- Process helpers

## 0.1.1

- Added the missing ASCII characters
- Fixed CLI help misprinting

## 0.1.0

- Rudimentary CLI SDK complete

## 0.0.2

- First usable version

## 0.0.1

- Initial version.
