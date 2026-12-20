# README

<img src="./static/logo.svg" width=50%>

[![Tests](https://github.com/BartSte/fzf-help/actions/workflows/test.yml/badge.svg?branch=main)](https://github.com/BartSte/fzf-help/actions/workflows/test.yml)

## Contents

<!--toc:start-->

- [Introduction](#introduction)
- [Supported platforms](#supported-platforms)
- [Dependencies](#dependencies)
- [Installation](#installation)
  - [Shell configuration](#shell-configuration)
  - [Migration from version 2](#migration-from-version-2)
- [Usage](#usage)
  - [Default option support](#default-option-support)
- [Configuration](#configuration)
- [Development notes](#development-notes)
  - [Default option extractor](#default-option-extractor)
  - [Help-message cache](#help-message-cache)
- [Tests](#tests)
- [Release process](#release-process)
- [Troubleshooting](#troubleshooting)
- [Contributing](#contributing)
- [License](#license)
<!--toc:end-->

## Introduction

`fzf-help` is an `fzf` extension that allows you to select command line options
of a given command. The options are retrieved from the command its `--help`
documentation, which is displayed in a preview window. Zsh, bash, and fish are
supported.

![demo](https://media.githubusercontent.com/media/BartSte/fzf-help/refs/heads/main/static/demo.gif)

## Supported platforms

Linux is the only tested platform.

On macOS, GNU `grep` must be available as `ggrep` or `grep`.

The project does not claim support for other platforms.

## Dependencies

Install `fzf`. You can also install `bat` for syntax highlighting in the
preview window.

- [fzf](https://github.com/junegunn/fzf)
- [bat](https://www.github.com/sharkdp/bat) (optional)

On Arch, you can install the required dependency with:

```zsh
sudo pacman -S fzf
```

You can install the optional `bat` dependency with `sudo pacman -S bat`.

## Installation

Choose one method. Each method uses a separate directory.

| Method | Install | Remove | Directory |
| --- | --- | --- | --- |
| Current user | `./install` | `./uninstall` | `$HOME/.local/share/fzf-help` |
| All users | `sudo ./install` | `sudo ./uninstall` | `/usr/local/share/fzf-help` |
| Arch Linux (AUR) | `yay -S fzf-help` | `sudo pacman -R fzf-help` | `/usr/share/fzf-help` |

For a manual installation, clone the repository first.

```sh
GIT_LFS_SKIP_SMUDGE=1 git clone https://github.com/BartSte/fzf-help.git
cd fzf-help
```

Run the install command from the table. The manual scripts select the directory
from the effective user ID. They never call `sudo`. Each manual installation
includes a copy of `uninstall` and a list of installed files in `.fzf-help-files`.
For version 3, the uninstaller removes only the files on that list and the list itself.

Manual upgrades use temporary hard links to back up the installed files.
If the file system does not support hard links, the upgrade stops before it
replaces any files. If a file move fails, the installer restores the previous
files. If recovery fails, the installer shows the backup directory.

### Shell configuration

The examples use the current user installation. For another method, replace
`$HOME/.local/share/fzf-help` with the directory from the table. Use only one
copy per shell. Press Ctrl+A after a command to select options.

For Zsh, add these lines to `~/.zshrc`.

```zsh
source "$HOME/.local/share/fzf-help/fzf-help.zsh"
zle -N fzf-help-widget
bindkey "^A" fzf-help-widget
```

For Bash, add these lines to `~/.bashrc`.

```bash
source "$HOME/.local/share/fzf-help/fzf-help.bash"
bind -x '"\C-a": fzf-help-widget'
```

For Fish, add these lines to `~/.config/fish/config.fish`.

```fish
source "$HOME/.local/share/fzf-help/fzf-help.fish"
bind \ca fzf-help-widget
```

### Migration from version 2

Version 3 still accepts `--user` for regular users and `--root` for root.
Both options now show a deprecation warning. If the option conflicts with
the effective user ID, the script stops before it changes files.

- **User installation**. Run `./install` as your regular user. The installer
  recognizes unmodified version 2 releases in `$HOME/.local/share/fzf-help`.
  It upgrades them in place and preserves unrelated files. The shell path
  stays the same. To remove an old user installation directly, run
  `./uninstall` from the version 3 repository.
- **Manual system installation**. Run `sudo ./install` to install in
  `/usr/local/share/fzf-help`. Update the `source` line in your shell
  configuration. Both scripts leave `/usr/share/fzf-help` unchanged.
  Remove only files from the old manual installation that no package owns.
- **AUR installation only**. Upgrade the package as usual. The path stays the same.

For a version 2 user installation, the scripts compare file names and contents
with the release files. This step requires `sha256sum` or `shasum`. If the
scripts cannot identify the release, move the old directory to a backup
location. Run `./install` again. Keep your changes and unrelated files from
the backup.

If you used both the old system installer and the AUR, **do not run the old
uninstaller**. It deletes the entire `/usr/share/fzf-help` directory.

Use `pacman -Qo` for each conflict. This example shows the command for one file.

```sh
pacman -Qo /usr/share/fzf-help/fzf-select-option-definitions.awk
```

If no package owns the file and it came from the manual installation, move
it to a backup location. Then reinstall the package and examine the result.

```sh
yay -S fzf-help
pacman -Qkk fzf-help
```

## Usage

As the demo shows, you can use `fzf-help` by typing `ctrl-a` after typing the
command you want to get help for. This will open `fzf` with a list of options
and the `--help` documentation in the preview window. You can press `ctrl-a`
again to toggle the preview window to the bottom or the right of the widget.
This is useful when you do not like page wrapping.

The selector lists each option once, in the order of its preview line.
Aliases on the same line appear from left to right. The selector makes a
best effort to find each definition. Help formats vary, so it can select
an example or a synopsis instead. If it finds no definition, it uses the
first match.

With `bat`, the preview highlights the selected line and omits text more than
half a window above it. Without `bat`, the preview shows the full help text
from the start.

### Default option support

The default extractor supports common Unix option names:

- A short name uses one hyphen and one supported ASCII character. Examples
  include `-h`, `-0`, `-?`, and `-.`.
- A long name uses two hyphens. It can contain ASCII letters, digits, hyphens,
  and underscores. Examples include `--help` and `--dry-run`.
- The U+2010 hyphen also works. A name cannot mix ASCII and U+2010 hyphens.

The extractor returns only the option name. For example, `--color=WHEN`
returns `--color`, and `--backup[=CONTROL]` returns `--backup`.

The extractor ignores ambiguous forms such as `-abc`, `-j8`, and
`-I/usr/include`. Set `CLI_OPTIONS_CMD` if a command uses a different option
grammar.

## Configuration

The following environment variables can be set to configure the behaviour of
`fzf-help`:

- `FZF_HELP_OPTS`: arguments to pass to `fzf` when you select options. Put one
  argument on each line. This format keeps spaces in an argument. The default
  value is:

  ```bash
  export FZF_HELP_OPTS=$'--multi\n--layout=reverse\n--preview-window=right,75%,wrap\n--height\n80%\n--bind\nctrl-a:change-preview-window(down,75%,nowrap|right,75%,nowrap)'
  ```

  For example, use `--prompt=Select an option` on one line to set a prompt
  that contains spaces.

  A value with no newline uses the legacy space-separated format.

- `FZF_HELP_SYNTAX`: set this variable to configure the `bat --language=`
  option. It defaults to `txt`. If you use `bat` version 0.21 or higher, you can
  set this variable to:

  ```bash
  export FZF_HELP_SYNTAX='help'
  ```

  to get syntax highlighting for the `--help` documentation. Older versions of
  `bat` do not support this syntax highlighting, therefore the default is `txt`.

- `HELP_MESSAGE_CMD`: controls the command that gets help text. By default,
  `fzf-help` runs the selected command with `--help`. If you set this value,
  `fzf-help` evaluates it as trusted Bash code. The `$cmd` variable contains
  validated command text. It can include an executable path or subcommands.
  For example, set it to `man -P cat "$cmd"` to use man pages.

- `HELP_MESSAGE_RC`: set this environment variable to a file you want to be
  sourced before getting the help message. Typically, this file will contain
  functions for which you want to get help. The file is trusted Bash code. When
  this variable is set, alias expansion is enabled for `HELP_MESSAGE_CMD`.

- `CLI_OPTIONS_CMD`: set this environment variable to the command you want to
  use to retrieve the command line options. When defining the command, ensure
  that the output is in the form of: the line number on which the option was
  found, a colon, and the name of the option (including the leading dashes).
  For example:

  ```txt
  line-number:--option1
  line-number:--option2
  line-number:--option3
  ```

  where `line-number` is used to highlight the line in the fzf preview window.
  The default command is:

  ```bash
  grep -o --line-number -P -- $RE
  ```

  where `$RE` is the regular expression that is used to match the command line
  options. You can also add this to your custom command by adding `$RE` in your
  command. This value is trusted shell code. For example, if you want to use
  `ag` instead of `grep`, you can set `CLI_OPTIONS_CMD` to:

  ```bash
  export CLI_OPTIONS_CMD='ag -o --numbers -- $RE'
  ```

  See [Default option extractor](#default-option-extractor) for the complete
  grammar and boundary rules.

- `FZF_HELP_LOG_PATH`: the preferred path to the log file. It takes precedence
  over `FZF_HELP_LOG`. The default is `~/.local/state/fzf-help.log`.

- `FZF_HELP_LOG`: the deprecated path to the log file. This variable remains
  supported for compatibility.

- `FZF_HELP_LOG_LINES`: the number of lines to keep in the log file. Defaults to
  `10000`.

## Development notes

### Default option extractor

`src/cli-options` scans the complete help message with a GNU `grep` PCRE. It
reports each match as `line-number:name`. Repeated matches remain in the
output, and each match keeps its source line number.

`src/fzf-select-option-definitions.awk` scans the cached help text once for
lines that start with an option. It checks each name and alias against the
extracted names. An argument placeholder, an aligned description, or an
indented description below the line makes a definition more likely.

The source assembles the PCRE from named boundary, long-name, and short-name
parts. This expanded expression has the same behavior:

```regex
(?x)
(?<![A-Za-z0-9_‐-])
(?:
  (?:--|‐‐)[A-Za-z0-9][A-Za-z0-9_-]*
  |
  (?:-|‐)[A-Za-z0-9?.:#@~]
)
(?=
  $
  | \s
  | [\[\](){}<>=\x27\x22\x60]
  | [,;:.!?](?=$|\s|[-‐\])}>\x27\x22\x60])
  | [/|](?=[-‐])
)
```

The escapes `\x27`, `\x22`, and `\x60` represent an apostrophe, a quotation
mark, and a backtick.

#### Name grammar

| Form | Prefix | Name rule |
| --- | --- | --- |
| Short | `-` or `‐` | Exactly one character from `[A-Za-z0-9?.:#@~]` |
| Long | `--` or `‐‐` | `[A-Za-z0-9][A-Za-z0-9_-]*` |

The two U+2010 forms preserve compatibility with the earlier extractor. Mixed
hyphen forms are not valid.

The long-name rule permits ASCII letters, digits, hyphens, and underscores.
The first name character must be an ASCII letter or digit.

#### Left boundary

The character before an option cannot be an ASCII letter, a digit, an
underscore, an ASCII hyphen, or a U+2010 hyphen. This rule rejects matches in
words and longer hyphen sequences.

The start of a line is a valid left boundary. Other punctuation characters
are also valid left boundaries.

#### Right boundary

One of these boundaries must follow the option name:

- The end of the line or a whitespace character.
- A square, round, curly, or angle bracket.
- An equals sign, an apostrophe, a quotation mark, or a backtick.
- Terminal punctuation: `,`, `;`, `:`, `.`, `!`, or `?`.
- A slash or pipe before another hyphen-prefixed option.

Terminal punctuation needs an additional boundary. The next character must
be the line end, whitespace, a supported hyphen, a closing bracket, or a
quote.

These rules support aliases such as `-h/--help` and `-h|--help`. They reject a
partial match from `--dotted.name`, `--name+value`, or `-I/usr/include`.

#### Supported results

| Help text | Extracted names |
| --- | --- |
| `--x` | `--x` |
| `--3way` | `--3way` |
| `--dry-run` | `--dry-run` |
| `--foo_bar` | `--foo_bar` |
| `--color=WHEN` | `--color` |
| `--backup[=CONTROL]` | `--backup` |
| `--file FILE` | `--file` |
| `-a`, `-Z`, `-0` | `-a`, `-Z`, `-0` |
| `-?`, `-.`, `-:`, `-#`, `-@`, `-~` | The same short names |
| `-o=FILE` | `-o` |
| `-F:` | `-F` |
| `-h, --help` | `-h`, `--help` |
| `[-h]` | `-h` |
| `` `--help` `` | `--help` |

`-F:` returns `-F` because the terminal colon is punctuation. The extractor
does not return argument text.

#### Unsupported results

The default PCRE ignores these complete forms. It does not return a
valid-looking prefix from them.

| Category | Examples |
| --- | --- |
| Markers and incomplete names | `--`, `-`, `---help`, `word--option` |
| Groups and multi-digit names | `-abc`, `-46Aa`, `-OO`, `-10` |
| Attached values | `-j8`, `-A2`, `-DNAME`, `-I/usr/include` |
| Single-hyphen long names | `-verbose`, `-name`, `-classpath` |
| Other grammars | `-XX:+UseG1GC`, `+f`, `++foo`, `/help` |
| Other dash characters | `—help`, `−h` |
| Other name characters | `--log.level`, `--name+value`, `--naïve`, `-é` |
| Text formatting | Names with ANSI escapes or line continuations |

The PCRE does not decide if matched text declares an option. For example, it
also matches `-1` in prose and `--help` in a URL path.

The PCRE does not decide if an option accepts a value. It returns only the
matched name.

`-abc` has several possible meanings. It can be a group, a single-hyphen long
name, or `-a` with an attached value. The default PCRE ignores this ambiguity.

Set `CLI_OPTIONS_CMD` for Windows-style, Java-style, or application-specific
option grammars. The custom command can use `$RE`, replace it, or use another
parser.

#### Changes from the earlier extractor

| Input category | New result | Classification |
| --- | --- | --- |
| `[=VALUE]` long arguments | Return the name before `[` | Correction |
| `=VALUE` long arguments | Return the name before `=` | Correction |
| Numeric and supported punctuation short names | Return the complete name | Correction |
| Groups and attached short values | Return no match | Intentional scope limit |
| Single-hyphen long names | Return no match | Intentional scope limit |
| Dotted, Unicode, and other long names | Return no match | Intentional scope limit |

### Help-message cache

Each `fzf-select-option` session creates one temporary help-message file. The
preview process reads this file. The selector removes the file when fzf exits.

A standalone `help-message <cmd>` call uses a temporary file only while the
command runs. It does not preserve a cache. A standalone `help-message` call
with no command prints no previous help message.

## Tests

Install `bat` before you run the tests.

Install the Git submodules before you run the tests:

```sh
git submodule update --init --recursive
```

Run all tests:

```sh
./bats test
```

The `./bats` file runs `./test/bats/bin/bats`.

For more information, see the [bats-core documentation](https://bats-core.readthedocs.io/en/stable/)

### Option regression tests

`test/option-corpus.bats` checks the option list, its order, and the preview
line for each name. The tests use fixed help text from
`test/static/option-corpus/`. They run without the original commands or
their shell completions.

Each row contains the expected names, a `|`, and the original help line.
Leave the first field empty for lines that add no options. For example:

```text
|Usage: example [-o <name>]
-o --origin|     -o<name>, --origin=<name>
```

To add a case, copy the relevant help lines and mark each name once on its
expected preview line. Add the file name without `.txt` to a `check_options`
call. Use the manual or a shell completion to check the names independently.
Completions can omit options or include names absent from the help text.

The fixtures include excerpts from command help and Git 2.56.1 manuals.
The curl 8.24.0 fixture contains the full `curl --help all` output. The Zsh
`_curl` completion confirmed all 333 names. The default extractor skips the
eight dotted names. The tests also use names from `_cat`, `_jq`, and `_bat`.

If `timeout` is available, a separate test adds 20,000 description lines to
the curl fixture. Its ten-second limit catches large startup delays.

## Release process

1. Make the release changes on `develop`.
2. Update `CHANGELOG.md` for the next version.
3. Merge `develop` into `main`.
4. Create a `vX.Y.Z` tag on `main`.
5. Push the tag.
6. The release workflow publishes an AUR package from this tag.

## Troubleshooting

If you encounter any issues, please report them on the issue tracker at:
[fzf-help issues](https://github.com/BartSte/fzf-help/issues).

Please note that `fzf-help` is tested on Linux only.

## Contributing

Contributions are welcome! Please see [CONTRIBUTING](./CONTRIBUTING.md) for
more information.

## License

Distributed under the [MIT License](./LICENCE).
