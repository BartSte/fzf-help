#!/usr/bin/env bats
load test_helper/bats-assert/load
load test_helper/bats-support/load
load helpers.bash

setup() {
    corpus=$(static option-corpus)
    export HELP_MESSAGE_CMD='cat "$BATS_TEST_TMPDIR/help.txt"'
}

check_options() {
    local command fixture expected
    for command in "$@"; do
        fixture="$corpus/$command.txt"
        printf 'Checking %s\n' "$command"
        # Each row lists the expected names before the first | and the help text after it.
        cut -d'|' -f2- "$fixture" > "$BATS_TEST_TMPDIR/help.txt"
        expected=$(awk -F'|' '{
            count = split($1, names, " ")
            for (i = 1; i <= count; i++) print NR ":" names[i]
        }' "$fixture")

        cat > "$BATS_TEST_TMPDIR/expected" <<EOF
stdin:
$(cut -d: -f2- <<<"$expected")

preview cmd:
cat '<cache>' | 'fzf-select-option-preview' '$expected' {n}
EOF
        run fzf-select-option -d "$command"
        assert_success
        diff -u "$BATS_TEST_TMPDIR/expected" <(printf '%s\n' "${output%%$'\n\nfzf_help_opts:'*}")
    done
}

@test "Coreutils option names and preview lines" {
    check_options cat cp cut head ls sort wc
}

@test "Git manual option names and preview lines" {
    check_options git-clone git-commit git-fetch git-log
}

@test "Search and text processing option names and preview lines" {
    check_options bat fd fzf grep jq rg sed
}

@test "Archive and network option names and preview lines" {
    check_options docker gzip tar wget curl
}

@test "A large manual opens within ten seconds" {
    command -v timeout >/dev/null || skip "Requires timeout"
    # Keep the number of options fixed while adding thousands of description lines.
    cut -d'|' -f2- "$corpus/curl.txt" > "$BATS_TEST_TMPDIR/help.txt"
    awk 'BEGIN { for (i = 1; i <= 20000; i++) print "        See --next for details." }' \
        >> "$BATS_TEST_TMPDIR/help.txt"

    run timeout 10 fzf-select-option -d curl
    assert_success
    assert_output --partial $'-:\n--next'
}
