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
    case "$1" in
        -h|--help)
            printf 'Usage: %s\nManual installation directory: %s\n' "$0" "$plugin_dir"
            exit 0
            ;;
        *)
            printf 'Unknown option: %s. Run %s as a regular user or as root.\n' "$1" "$0" >&2
            exit 1
            ;;
    esac
}

read_manifest() {
    local name
    installed_files=()
    if [[ -L $plugin_dir || -L $manifest || ( -e $manifest && ! -f $manifest ) ]]; then
        printf 'Invalid installation directory or file list: %s\n' "$plugin_dir" >&2
        exit 1
    fi
    if [[ ! -f $manifest ]]; then
        return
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
