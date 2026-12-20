# Changelog - fzf-help

This document describes the changes that were made to the software for each
version. The changes are described concisely, to make it comprehensible for the
user. A change is always categorized based on the following types:

- Bug: a fault in the software is fixed.
- Feature: a functionality is added to the program.
- Improvement: a functionality in the software is improved.
- Task: a change is made to the repository that has no effect on the source
  code.

If a change is breaking, this is mentioned and a major version is released.

# 3.0.0

## Improvement

- **Breaking**: The manual scripts now use the effective user ID and never
  call `sudo`. Regular users install in `$HOME/.local/share/fzf-help`.
  Root installs in `/usr/local/share/fzf-help`. See the
  [migration instructions](README.md#migration-from-version-2).
- The manual scripts recognize unmodified version 2 user installations.
  They leave old system installations in `/usr/share/fzf-help` unchanged.
- Manual upgrades and removal preserve unrelated files. The AUR package keeps
  `/usr/share/fzf-help` and no longer includes the manual uninstaller.

## Deprecated

- The manual scripts still accept `--user` for regular users and `--root` for
  root. Both options show a warning.

# 2.5.0

## Improvement

- The selector now shows each option once and opens its definition in the
  preview when it can identify the definition line.

# 2.4.1

## Task

- The AUR release workflow now uses an existing deploy-action version.

# 2.4.0

## Bug

- The selector accepts one-character long options and rejects extra commands.
- The shell integrations work when their path contains spaces.
- `FZF_HELP_OPTS` preserves spaces in each fzf argument.
- The selector displays its empty preview if it finds no options.
- The shell widgets preserve the command buffer when selection fails.
- The help command does not run shell syntax from the command buffer.
- The logger no longer writes device paths to the program output.
- Each selector session now uses and removes its own help-message cache file.
- The option extractor now returns complete names for its documented Unix
  grammar.

## Deprecated

- `FZF_HELP_LOG` is deprecated. Use `FZF_HELP_LOG_PATH`.

## Task

- The AUR package now downloads the release tag.
- The release process and repository templates are updated.

# 2.3.2

## Bug

- The `.gitattributes` file for `git lfs` now ensures that the lfs files are
  not downloaded by default, as this caused the AUR PKGBUILD to fail.

# 2.3.1

## Bug

- Gif is not downloaded anymore during manual installation.
- Options started at the beginning of the line were not included in regex.

# 2.3.0

## Bug

- Fix PKGBUILD.

# 2.2.0

## Features

- added support for aliases by allowing a script to be sourced before getting
  the help message.
- Added logger.

# 2.1.2

## Improvements

- Added PKGBUILD for Arch Linux.

# 2.1.1

## Bug

- The fzf-help.bash/fish/zsh files are sourced by the user. These files
  contained a global variable called `this_dir`, which can get in the way of
  other scripts, as it is not very unique. The variable is now renamed to
  `_fzf_help_directory`.

# 2.1.0

## Features

- Added the CLI_OPTIONS_CMD variable to configure the command that is used by
  the cli-options script.

## Improvements

- The `ag` dependency is now optional.
- The `batcat` command is supported as an alternative to `bat`.
- The `bat` dependency is now optional as the `cat` command is used as a
  fallback. A warning is shown when `bat` is not installed. This warning can be
  disabled by setting the `FZF_HELP_BAT_WARNING` environment variable to `false`.
- Unitests are added to the `test` directory.
- The test runner called `bats` is added as a git submodule.
- The tests are executed in as a GitHub action in a pipeline.

# 2.0.1

## Bug

- The default value of `FZF_HELP_SYNTAX` was set to `txt` instead of `help` to
  support older versions of `bat`.

# 2.0.0

## Features

- Added FZF_HELP_SYNTAX environment variable to configure the syntax
  highlighting of the fzf preview window.
- Added support for the fish shell.

## Improvements

- **Breaking**: Refactored the install and uninstall scripts. The install
  directory is now `/usr/share/fzf-help` for root installations and
  `$HOME/.local/share/fzf-help` for user installations, independent of the shell.

# 1.1.0

## Features

- Added user installation

# 1.0.1

## Bug

- Added --bash option to uninstall script

# 1.0.0

## Features

- short options (-h) are now supported

## Improvements

- the options are now selected based on their index in the opts list. This is
  faster and more reliable. Duplicate options are now expected as this is
  desired: when scrolling through the options, the preview window will show each
  line where an option is mentioned.
- changed the names of the commands and the environment variables to be more
  descriptive.
- `bat-cli-options` was renamed to `fzf-select-option-preview`.

# 0.4

## Features

- supports both bash and zsh.

# 0.3

## Features

- Added the `--multi` option to fzf

# 0.2

## Features

- Added syntax highlighting for `bat-cli-options`.

# 0.1

## Features

- Added `$CLI_OPTIONS_CMD`.

## Bug

- shebangs were not compatible with macos
- LBUFFER was used instead of BUFFER in `fzf-help.zsh`

# 0.0

## Features

- Added `cli-options`.
- Added `bat-cli-options`.
- Added `fzf-select-options`.
- Added "right-bottom-toggle" for the preview window.
