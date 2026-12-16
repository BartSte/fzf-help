#!/usr/bin/env bats
# vim: ft=bash
load test_helper/bats-assert/load
load test_helper/bats-support/load
load helpers.bash

setup() {
    file=$(static "mv-help.txt")
    export HELP_MESSAGE_CMD="cat \"$file\""
}

teardown() {
    unset HELP_MESSAGE_CMD
}

@test "Run with -h" {
    fzf-select-option -h
}

@test "Run with --help" {
    fzf-select-option --help
}

@test "Run empty" {
    run fzf-select-option <<< ""
}

@test "Run with mv command" {
    run fzf-select-option -d mv
    assert_output "$(cat_static fzf-select-option-mv.txt)"
}

@test "Lists each option once in definition order, including aliases" {
    local help input_list
    help=$(static option-definitions-help.txt)
    export HELP_MESSAGE_CMD="cat \"$help\""

    run fzf-select-option -d example

    assert_success
    input_list=$(sed -n '/^stdin:$/,/^$/ { /^stdin:$/d; /^$/d; p; }' <<<"$output")
    assert_equal "$input_list" $'-f\n--force\n--plain\n--orphan'
    assert_output --partial $'3:-f\n3:--force\n6:--plain\n7:--orphan'
}

@test "Finds definitions that the option extractor missed" {
    local input_list
    export CLI_OPTIONS_CMD="cat >/dev/null; printf '%s\\n' '8:--backup' '22:--update'"

    run fzf-select-option -d mv

    assert_success
    input_list=$(sed -n '/^stdin:$/,/^$/ { /^stdin:$/d; /^$/d; p; }' <<<"$output")
    assert_equal "$input_list" $'--backup\n--update'
    assert_output --partial $'7:--backup\n20:--update'
}

@test "Previews git clone options in a formatted manual" {
    local help definition
    help="$BATS_TEST_TMPDIR/git-clone-help.txt"
    export HELP_MESSAGE_CMD="cat \"$help\""

    for definition in \
        $'    \e[1m-o\e[22m <name>, \e[1m--origin\e[22m <name>' \
        $'    -\b-o\bo <name>, -\b--\b-o\bor\bri\big\bgi\bin\bn <name>'; do
        printf '%s\n' 'SYNOPSIS' '    git clone [-o <name>] [--origin <name>]' 'OPTIONS' \
            "$definition" '        Use <name> for the remote.' > "$help"

        run fzf-select-option -d 'git clone'

        assert_success
        assert_output --partial $'4:-o\n4:--origin'
    done
}

@test "Previews git clone definitions with attached arguments" {
    export HELP_MESSAGE_CMD="cat <<'HELP'
    git clone [-o <name>] [-b <name>] [-u <upload-pack>]
OPTIONS
    -o<name>, --origin=<name>
    -b<name>, --branch=<name>
    -u<upload-pack>, --upload-pack=<upload-pack>
HELP"

    run fzf-select-option -d 'git clone'

    assert_success
    assert_output --partial $'3:-o\n3:--origin\n4:-b\n4:--branch\n5:-u\n5:--upload-pack'
}

@test "Keeps complete option names in order in the synopsis and alias list" {
    export HELP_MESSAGE_CMD="printf '%s\n' 'Usage: cmd [-h] [--foo] [-x] [-f]' '  --help, -h  Show help.'"

    run fzf-select-option -d example

    assert_success
    assert_output --partial $'1:--foo\n1:-x\n1:-f\n2:--help\n2:-h'
}

@test "Extracts options and finds definitions in formatted help" {
    local help
    help=$(static formatted-option-definitions-help.txt)
    export HELP_MESSAGE_CMD="printf '%b' \"\$(cat \"$help\")\""

    run fzf-select-option -d example

    assert_success
    assert_output --partial $'stdin:\n-t\n--target-directory\n-T\n--no-target-directory\n--help\n--version\n'
    assert_output --partial $'3:-t\n3:--target-directory\n5:-T\n5:--no-target-directory\n7:--help\n8:--version'
}

@test "Returns only the selected option name" {
    local fzf_dir help
    fzf_dir="$BATS_TEST_TMPDIR/fzf-bin"
    help=$(static option-definitions-help.txt)
    mkdir "$fzf_dir"
    printf '%s\n' '#!/usr/bin/env bash' 'read -r selection' 'printf "%s\\n" "$selection"' > "$fzf_dir/fzf"
    chmod +x "$fzf_dir/fzf"
    export HELP_MESSAGE_CMD="cat \"$help\""

    run env PATH="$fzf_dir:$PATH" fzf-select-option example

    assert_success
    assert_output '-f'
}

@test "Trims trailing whitespace from command input" {
    run fzf-select-option -d <<< $'mv \t'

    assert_success
    assert_output "$(cat_static fzf-select-option-mv.txt)"
}
    
@test "Run with mv command and FZF_HELP_OPTS" {
    unset FZF_HELP_OPTS
    export FZF_HELP_OPTS=$'--foo\n--bar'
    run fzf-select-option -d mv
    assert_output "$(cat_static fzf-select-option-mv-fzf_help_opts.txt)"
}

@test "Supports legacy space-separated fzf arguments" {
    export FZF_HELP_OPTS="--foo --bar"

    run fzf-select-option -d mv

    assert_success
    assert_output "$(cat_static fzf-select-option-mv-fzf_help_opts.txt)"
}

@test "Sources the Bash integration from a path with spaces" {
    local source_dir source_file
    source_dir="$BATS_TEST_TMPDIR/source directory"
    source_file="$source_dir/fzf-help.bash"
    mkdir "$source_dir"
    cp "$BATS_TEST_DIRNAME/../src/fzf-help.bash" "$source_file"

    run bash -c 'source "$1"; printf "%s\\n" "$_fzf_help_directory"' bash "$source_file"

    assert_success
    assert_output "$source_dir"
}

@test "Sources the Zsh integration from a path with spaces" {
    local source_dir source_file
    source_dir="$BATS_TEST_TMPDIR/source directory"
    source_file="$source_dir/fzf-help.zsh"
    mkdir "$source_dir"
    cp "$BATS_TEST_DIRNAME/../src/fzf-help.zsh" "$source_file"

    run zsh -fc 'source "$1"; print -r -- "$_fzf_help_directory"' zsh "$source_file"

    assert_success
    assert_output "$source_dir"
}

@test "Reject two command arguments" {
    run fzf-select-option mv cp

    assert_failure
    assert_output 'Only one command argument is allowed.'
}

@test "Passes an fzf argument with spaces as one argument" {
    local fzf_dir
    fzf_dir="$BATS_TEST_TMPDIR/fzf-bin"
    mkdir "$fzf_dir"
    printf '%s\n' '#!/usr/bin/env bash' 'printf "<%s>\\n" "$@"' > "$fzf_dir/fzf"
    chmod +x "$fzf_dir/fzf"
    export FZF_HELP_OPTS=$'--prompt=Select an option\n--height\n80%'

    run env PATH="$fzf_dir:$PATH" FZF_HELP_OPTS="$FZF_HELP_OPTS" fzf-select-option mv

    assert_success
    assert_output --partial '<--prompt=Select an option>'
}

@test "Run with a help message that has no options" {
    local fzf_dir preview_file selection_file
    fzf_dir="$BATS_TEST_TMPDIR/fzf-bin"
    preview_file="$BATS_TEST_TMPDIR/preview-command"
    selection_file="$BATS_TEST_TMPDIR/selection"
    mkdir "$fzf_dir"
    printf '%s\n' \
        '#!/usr/bin/env bash' \
        'set -euo pipefail' \
        'read -r selection' \
        'printf "%s\\n" "$selection" > "$FZF_HELP_TEST_SELECTION_FILE"' \
        'while [[ $# -gt 0 ]]; do' \
        '    if [[ $1 == --preview ]]; then' \
        '        printf "%s\\n" "$2" > "$FZF_HELP_TEST_PREVIEW_FILE"' \
        '        break' \
        '    fi' \
        '    shift' \
        'done' \
        'printf "%s\\n" "$selection"' > "$fzf_dir/fzf"
    chmod +x "$fzf_dir/fzf"
    export HELP_MESSAGE_CMD="printf 'No options\n'"

    run env \
        PATH="$fzf_dir:$PATH" \
        FZF_HELP_TEST_PREVIEW_FILE="$preview_file" \
        FZF_HELP_TEST_SELECTION_FILE="$selection_file" \
        fzf-select-option example

    assert_failure
    assert_output ""
    assert_equal "$(<"$selection_file")" "No options available."
    assert_equal "$(<"$preview_file")" 'echo "No help page or options found for example"'
}

@test "Uses a unique cache file for each selector session" {
    local fzf_dir first_preview first_cache second_preview second_cache
    fzf_dir="$BATS_TEST_TMPDIR/fzf-bin"
    mkdir "$fzf_dir"
    printf '%s\n' '#!/usr/bin/env bash' 'while [[ $# -gt 0 ]]; do' '    if [[ $1 == --preview ]]; then' '        cache=$(printf "%s\\n" "$2" | sed -n "s/^cat '\''\\(.*\\)'\'' |.*$/\\1/p")' '        printf "cache=%s\\n" "$cache"' '        cat "$cache"' '        exit 0' '    fi' '    shift' 'done' > "$fzf_dir/fzf"
    chmod +x "$fzf_dir/fzf"

    run env PATH="$fzf_dir:$PATH" fzf-select-option mv
    assert_success
    first_preview="${output%%$'\n'*}"
    first_cache=${first_preview#cache=}
    [ ! -e "$first_cache" ]

    run env PATH="$fzf_dir:$PATH" fzf-select-option mv
    assert_success
    second_preview="${output%%$'\n'*}"
    second_cache=${second_preview#cache=}
    [ ! -e "$second_cache" ]
    [ "$first_cache" != "$second_cache" ]
}
