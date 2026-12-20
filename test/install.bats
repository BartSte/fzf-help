#!/usr/bin/env bats
# vim: ft=bash
load test_helper/bats-assert/load
load test_helper/bats-support/load

setup() {
    project="$BATS_TEST_DIRNAME/.."
    repo="$BATS_TEST_TMPDIR/source tree"
    mkdir "$repo"
    cp -R "$project"/{install,uninstall,manual-install.bash,src} "$repo/"
    export HOME="$BATS_TEST_TMPDIR/home with spaces"
    plugin_dir="$HOME/.local/share/fzf-help"
}

setup_user() {
    if (( EUID == 0 )); then
        skip "The user installer needs a regular user"
    fi
}

@test "A user can upgrade and remove a manual installation without losing other files" {
    setup_user
    touch "$repo/src/old-file"
    "$repo/install"
    for file in "$repo"/src/*; do
        cmp "$file" "$plugin_dir/${file##*/}"
    done
    [ -x "$plugin_dir/fzf-select-option" ]
    [ -f "$plugin_dir/old-file" ]
    touch "$plugin_dir/other"
    rm "$repo/src/old-file"
    printf 'new version\n' > "$repo/src/cli-options"

    "$repo/install"
    [ ! -e "$plugin_dir/old-file" ]
    cmp "$repo/src/cli-options" "$plugin_dir/cli-options"
    [ -f "$plugin_dir/other" ]

    "$plugin_dir/uninstall"
    [ "$(ls -A "$plugin_dir")" = other ]
    "$repo/uninstall"
    [ -f "$plugin_dir/other" ]
}

@test "A failed copy leaves the previous installation intact" {
    setup_user
    "$repo/install"
    cp -R "$plugin_dir" "$BATS_TEST_TMPDIR/before"
    ln -s missing "$repo/src/broken"
    run "$repo/install"
    assert_failure
    diff -r "$BATS_TEST_TMPDIR/before" "$plugin_dir"
}

@test "The installer keeps the old files until it can move the replacements" {
    setup_user
    touch "$repo/src/old-file"
    "$repo/install"
    rm "$repo/src/old-file"
    cp -R "$plugin_dir" "$BATS_TEST_TMPDIR/before"
    printf '#!/bin/sh\nexit 1\n' > "$repo/mv"
    chmod +x "$repo/mv"
    run env PATH="$repo:$PATH" "$repo/install"
    assert_failure
    diff -r "$BATS_TEST_TMPDIR/before" "$plugin_dir"
}

@test "The scripts reject old flags and unknown arguments before changing files" {
    setup_user
    "$repo/install"
    for script in install uninstall; do
        run "$repo/$script" --help
        assert_success
        assert_output --partial "$plugin_dir"
        for arg in --root --user --unknown ''; do
            run "$repo/$script" "$arg"
            assert_failure
        done
    done
    [ -x "$plugin_dir/uninstall" ]
}

@test "The scripts leave an untracked installation alone" {
    setup_user
    mkdir -p "$plugin_dir"
    printf 'keep\n' > "$plugin_dir/cli-options"
    run "$repo/install"
    assert_failure
    "$repo/uninstall"
    [ "$(cat "$plugin_dir/cli-options")" = keep ]
}

@test "The scripts refuse a linked installation directory" {
    setup_user
    "$repo/install"
    mv "$plugin_dir" "$HOME/other"
    ln -s "$HOME/other" "$plugin_dir"
    for script in install uninstall; do
        run "$repo/$script"
        assert_failure
    done
    [ -x "$HOME/other/uninstall" ]
}

@test "The uninstaller rejects paths outside the installation before removal" {
    setup_user
    "$repo/install"
    touch "$plugin_dir/../other"
    printf '../other\n' >> "$plugin_dir/.fzf-help-files"
    run "$repo/uninstall"
    assert_failure
    [ -f "$plugin_dir/../other" ]
    [ -x "$plugin_dir/uninstall" ]
}

@test "The AUR package contains the runtime files only" {
    cp "$project/LICENCE" "$repo/"
    "$project/deploy/make-pkgbuild" v3.0.0 > "$BATS_TEST_TMPDIR/PKGBUILD"
    export srcdir="$BATS_TEST_TMPDIR" pkgdir="$BATS_TEST_TMPDIR/package"
    ln -s "$repo" "$srcdir/fzf-help"
    run bash -ec 'source "$1"; package' bash "$BATS_TEST_TMPDIR/PKGBUILD"
    assert_success
    diff -r "$repo/src" "$pkgdir/usr/share/fzf-help"
    [ -f "$pkgdir/usr/share/licenses/fzf-help/LICENCE" ]
}
