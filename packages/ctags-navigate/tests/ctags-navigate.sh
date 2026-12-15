#!/usr/bin/env bash
# Integration tests for the ctags-navigate backend.
#
# Run with:
#   bash ctags-navigate/tests/ctags-navigate.sh

set -euo pipefail

SUBJECT=${SUBJECT:-$(cd "$(dirname "$0")/.." && pwd)/dot-local/bin/ctags-navigate}
TMP=$(mktemp -d "${TMPDIR:-/tmp}/ctags-navigate-test.XXXXXX")
trap 'rm -rf "$TMP"' EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
    exit 1
}

assert_eq() {
    local expected=$1 actual=$2 label=${3:-value}
    [[ $expected == "$actual" ]] ||
        fail "$label: expected [$expected], got [$actual]"
}

assert_contains() {
    local file=$1 needle=$2
    grep -Fq -- "$needle" "$file" ||
        fail "$file does not contain [$needle]"
}

assert_not_contains() {
    local file=$1 needle=$2
    if grep -Fq -- "$needle" "$file"; then
        fail "$file still contains [$needle]"
    fi
}

run() {
    (cd "$PROJECT" && CTAGS_NAVIGATE_STATE_DIR="$TMP/state" \
        CTAGS_NAVIGATE_CTAGS="$TMP/ctags-wrap" "$BASH" "$SUBJECT" "$@")
}

run_state() {
    local state=$1
    shift
    (cd "$PROJECT" && CTAGS_NAVIGATE_STATE_DIR="$state" \
        CTAGS_NAVIGATE_CTAGS="$TMP/ctags-wrap" "$BASH" "$SUBJECT" "$@")
}

ctags_calls() {
    if [[ -f $TMP/ctags.log ]]; then
        grep -c -- ' -L ' "$TMP/ctags.log" || true
    else
        printf '0\n'
    fi
}

own_parts() {
    local root=$1
    find "$root/own" -type f -name '*.tags' 2>/dev/null | wc -l
}

PROJECT=$TMP/project
mkdir -p "$PROJECT/src" "$PROJECT/crates/foo/src"
printf 'fn helper() {}\nfn main() { helper(); }\n' >"$PROJECT/src/main.rs"
printf 'local function lua_fn() end\n' >"$PROJECT/src/a.lua"
printf 'pub fn rust_fn() {}\n' >"$PROJECT/crates/foo/src/lib.rs"

cat >"$TMP/ctags-wrap" <<EOF
#!/bin/sh
printf '%s\n' "\$*" >> "$TMP/ctags.log"
exec ctags "\$@"
EOF
chmod +x "$TMP/ctags-wrap"

git -C "$PROJECT" init -q
git -C "$PROJECT" add .
git -C "$PROJECT" -c user.email=test@example.com -c user.name=test commit -qm init

MASTER=$(run --ensure-index)
[[ -f $MASTER ]] || fail "master tags file was not created: $MASTER"
assert_eq "$(run --tags-path)" "$MASTER" "tags path is stable"
assert_contains "$MASTER" "rust_fn"
assert_contains "$MASTER" "lua_fn"
assert_contains "$MASTER" "helper"

PROJECT_CACHE=${MASTER%/tags}
assert_eq 2 "$(grep -c . "$PROJECT_CACHE/manifest")" "directory parts"
[[ $(own_parts "$PROJECT_CACHE") -ge 2 ]] || fail "own parts were not cached"
[[ ! -d $PROJECT_CACHE/lock ]] || fail "index lock was not released"
assert_eq 1 "$(ctags_calls)" "first build batches all directories"

run --ensure-index >/dev/null
assert_eq 1 "$(ctags_calls)" "unchanged project reuses parts"

printf 'fn changed() {}\n' >>"$PROJECT/src/main.rs"
run --ensure-index >/dev/null
assert_eq 2 "$(ctags_calls)" "changed directory only"
assert_contains "$MASTER" "changed"

mkdir -p "$PROJECT/newdir"
printf 'fn new_dir_symbol() {}\n' >"$PROJECT/newdir/new.rs"
run --ensure-index >/dev/null
assert_eq 3 "$(ctags_calls)" "new directory"
assert_contains "$MASTER" "new_dir_symbol"

run --declarations rust_fn >"$TMP/decl"
assert_contains "$TMP/decl" "crates/foo/src/lib.rs"
run --references helper >"$TMP/refs"
assert_contains "$TMP/refs" "src/main.rs"
run --complete rust >"$TMP/complete"
assert_contains "$TMP/complete" "rust_fn"
run --complete >"$TMP/complete-all"
assert_contains "$TMP/complete-all" "rust_fn"
run --non-interactive zzznomatch >/dev/null

rm -f "$PROJECT/crates/foo/src/lib.rs"
before_parts=$(own_parts "$PROJECT_CACHE")
run --ensure-index >/dev/null
after_parts=$(own_parts "$PROJECT_CACHE")
assert_eq $((before_parts - 1)) "$after_parts" "removed directory part is pruned"
assert_eq 3 "$(ctags_calls)" "removing files needs no ctags run"
assert_not_contains "$MASTER" "rust_fn"

ROOT_OUTPUT=$(run --root)
assert_contains <(printf '%s\n' "$ROOT_OUTPUT") "$PROJECT"

PLAIN=$TMP/plain
mkdir -p "$PLAIN"
if (cd "$PLAIN" && CTAGS_NAVIGATE_STATE_DIR="$TMP/state" \
    "$BASH" "$SUBJECT" --tags-path 2>"$TMP/plain.err"); then
    fail "non-Git directory should be refused"
fi
assert_contains "$TMP/plain.err" "not inside a Git work tree"

cat >"$TMP/fake-git" <<'EOF'
#!/bin/sh
if [ "$1" = rev-parse ]; then
    printf '/\n'
    exit 0
fi
exec git "$@"
EOF
chmod +x "$TMP/fake-git"
if (cd "$PROJECT" && CTAGS_NAVIGATE_GIT="$TMP/fake-git" \
    CTAGS_NAVIGATE_STATE_DIR="$TMP/state" "$BASH" "$SUBJECT" --tags-path \
    2>"$TMP/root.err"); then
    fail "filesystem root should be refused"
fi
assert_contains "$TMP/root.err" "refusing to index the filesystem root"

# Regression coverage for stale caches and unusual but valid path names.
STALE=$TMP/stale
mkdir -p "$STALE/src" "$STALE/-dashdir"
printf 'fn original_fn() {}\n' >"$STALE/src/main.rs"
printf 'def accented_fn():\n    return 1\n\naccented_fn()\n' >"$STALE/café.py"
printf 'def colon_symbol():\n    return 1\n\ncolon_symbol()\n' >"$STALE/weird:name.py"
printf 'fn dash_fn() {}\n' >"$STALE/-dash.rs"
printf 'fn dashdir_fn() {}\n' >"$STALE/-dashdir/inner.rs"
printf 'fn 你好() {}\nfn 日本語() {}\n' >"$STALE/unicode.rs"
printf 'See details here.\n' >"$STALE/notes.txt"
printf '# !Bang\n' >"$STALE/notes.md"
git -C "$STALE" init -q
git -C "$STALE" add .
git -C "$STALE" -c user.email=test@example.com -c user.name=test commit -qm init

PROJECT=$STALE
STALE_MASTER=$(run --ensure-index)
assert_contains "$STALE_MASTER" "dash_fn"
assert_contains "$STALE_MASTER" "dashdir_fn"
assert_contains "$STALE_MASTER" "accented_fn"
assert_contains "$STALE_MASTER" "colon_symbol"
assert_contains "$STALE_MASTER" "你好"
run --declarations 你好 >"$TMP/unicode-decl"
assert_contains "$TMP/unicode-decl" "unicode.rs"
run --declarations '!Bang' >"$TMP/bang-decl"
assert_contains "$TMP/bang-decl" "notes.md"
run --references details >"$TMP/plain-ref"
assert_contains "$TMP/plain-ref" "notes.txt"

run --references accented_fn >"$TMP/accent-refs"
assert_contains "$TMP/accent-refs" "café.py"
run --references colon_symbol >"$TMP/colon-refs"
assert_contains "$TMP/colon-refs" "weird:name.py"

printf 'fn dirty_fn() {}\n' >>"$STALE/src/main.rs"
run --ensure-index >/dev/null
assert_contains "$STALE_MASTER" "dirty_fn"
printf 'fn dirty_two() {}\n' >>"$STALE/src/main.rs"
run --ensure-index >/dev/null
assert_contains "$STALE_MASTER" "dirty_two"
git -C "$STALE" checkout -- src/main.rs
run --ensure-index >/dev/null
assert_not_contains "$STALE_MASTER" "dirty_fn"
assert_contains "$STALE_MASTER" "original_fn"

git -C "$STALE" update-index --assume-unchanged src/main.rs
printf 'fn hidden_fn() {}\n' >>"$STALE/src/main.rs"
run --ensure-index >/dev/null
assert_contains "$STALE_MASTER" "hidden_fn"
git -C "$STALE" update-index --no-assume-unchanged src/main.rs
git -C "$STALE" checkout -- src/main.rs

printf 'fn untracked_fn() {}\n' >"$STALE/untracked.rs"
run --ensure-index >/dev/null
assert_contains "$STALE_MASTER" "untracked_fn"
rm -f "$STALE/untracked.rs"
run --ensure-index >/dev/null
assert_not_contains "$STALE_MASTER" "untracked_fn"

for state in "$TMP/state dir" "$TMP/state\\dir"; do
    spaced_master=$(run_state "$state" --ensure-index)
    assert_contains "$spaced_master" "original_fn"
done

printf 'PASS ctags-navigate backend tests\n'
