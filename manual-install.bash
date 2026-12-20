# Shared by the manual installer and uninstaller.
if (( EUID == 0 )); then
    plugin_dir=/usr/local/share/fzf-help
else
    plugin_dir="${HOME:?}/.local/share/fzf-help"
fi
manifest="$plugin_dir/.fzf-help-files"

parse_args() {
    if (( $# == 0 )); then
        return
    fi
    if (( $# > 1 )); then
        printf 'Use only one option. See %s --help.\n' "$0" >&2
        exit 1
    fi
    case "$1" in
        -h|--help)
            printf 'Usage: %s [--user | --root]\nManual installation directory: %s\n' "$0" "$plugin_dir"
            printf 'Deprecated: --user for regular users, --root for root. Omit both options.\n'
            exit 0
            ;;
        --user|--root)
            printf 'Warning: %s is deprecated. Omit this option.\n' "$1" >&2
            if [[ $1 == --root && $EUID != 0 ]]; then
                printf 'For a system installation, run sudo %q.\n' "$0" >&2
                exit 1
            elif [[ $1 == --user && $EUID == 0 ]]; then
                printf 'Run %q as a regular user without sudo.\n' "$0" >&2
                exit 1
            fi
            ;;
        *)
            printf 'Unknown option: %s. See %s --help.\n' "$1" "$0" >&2
            exit 1
            ;;
    esac
}

check_system_directory() {
    local system_dir=/usr/share/fzf-help
    if [[ $plugin_dir -ef $system_dir || ${plugin_dir%/*} -ef /usr/share ]]; then
        printf 'The manual directory points to %s. No files changed.\n' "$system_dir" >&2
        exit 1
    fi
    if [[ ! -f $manifest && -f $system_dir/fzf-select-option ]]; then
        printf 'Found %s. This script leaves it unchanged.\n' "$system_dir" >&2
        printf 'If you switch to a manual installation, use %s in your shell configuration.\n' "$plugin_dir" >&2
        printf 'Do not run the old uninstaller. Use pacman for AUR files. See "Migration from version 2" in README.md.\n' >&2
    fi
}

# Version 2 had no manifest. Match only complete, unmodified releases.
read_legacy_files() {
    local name digest
    local -a names=() checksum=(sha256sum)
    for name in cli-options fzf-help-log fzf-help.bash fzf-help.fish fzf-help.zsh \
        fzf-select-option fzf-select-option-definitions.awk fzf-select-option-preview \
        fzf-select-option-strip-formatting.awk help-message make-temp uninstall; do
        if [[ -L $plugin_dir/$name ]]; then
            return 1
        fi
        if [[ -f $plugin_dir/$name ]]; then
            names+=("$name")
        fi
    done

    # In a clean version 2 install directory: LC_ALL=C; sha256sum * | sha256sum
    if ! command -v sha256sum >/dev/null; then
        checksum=(shasum -a 256)
    fi
    digest=$(CDPATH="" cd -- "$plugin_dir" && "${checksum[@]}" "${names[@]}" | "${checksum[@]}") || return 1
    case ${digest%% *} in
        782d66ed7003bd5a29d56d8333ef4de65d23b2a032463129a3684510e7553578) ;; # 2.0.0
        c65a5836848a6b1fa6c23d185c0180f305fc4319109e16491fd69c8e343baa6e) ;; # 2.0.1
        3ac0018374413837a8e6bbc46a66ec44fc352e3a29f9680abc2bfae7d2c82c41) ;; # 2.1.0
        3fd8c226cbf9b980bc98ad7ea073d5e1d6c3bfc6dda0849faaa37ae4bf414a62) ;; # 2.1.1
        3058e35d4fba8c95566616cc4ddf662f72a0ca9152db1e946617ed787dcefed7) ;; # 2.1.2
        0b3141cce2ca062c30e63da0141fe9ddefe2c8830ae0f54bd63c916ddedfe4a4) ;; # 2.2.0, 2.3.0
        c99eb36ddefbe46a6a04726722236b0e74960eb537ac077bd78812a41deb2631) ;; # 2.3.1, 2.3.2
        366e65f1ffbb8461e57ce921999cb96b7030e22dc9c272a6cc31163f113d7a3c) ;; # 2.4.0, 2.4.1
        94bdee2890d3a51d897451117d4b1390223a8c8b99d5062f2e6e7c987a1c6c50) ;; # 2.5.0
        *) return 1 ;;
    esac
    for name in "${names[@]}"; do
        installed_files+=("$plugin_dir/$name")
    done
    printf 'Found a version 2 user installation in %s.\n' "$plugin_dir"
}

read_manifest() {
    local name
    installed_files=()
    check_system_directory
    if [[ -L $plugin_dir || -L $manifest || ( -e $manifest && ! -f $manifest ) ]]; then
        printf 'Invalid installation directory or file list: %s\n' "$plugin_dir" >&2
        exit 1
    fi
    if [[ ! -f $manifest ]]; then
        if (( EUID != 0 )) && [[ -f $plugin_dir/fzf-select-option ]]; then
            if ! read_legacy_files; then
                printf 'Unrecognized files in %s. See "Migration from version 2" in README.md.\n' "$plugin_dir" >&2
                exit 1
            fi
        fi
        return 0
    fi

    # Only accept files directly inside this directory, even if the list changed.
    while IFS= read -r name || [[ -n $name ]]; do
        if [[ -z $name || $name == .* || $name == */* || -d $plugin_dir/$name ]]; then
            printf 'Invalid file name in %s.\n' "$manifest" >&2
            exit 1
        fi
        installed_files+=("$plugin_dir/$name")
    done < "$manifest"
}
