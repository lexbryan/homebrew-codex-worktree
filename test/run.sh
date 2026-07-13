#!/usr/bin/env bash
set -euo pipefail

fail() {
  printf 'not ok - %s\n' "$*" >&2
  exit 1
}

assert_contains() {
  local haystack="$1"
  local needle="$2"
  local label="$3"

  case "$haystack" in
    *"$needle"*) ;;
    *) fail "$label: expected to find '$needle'" ;;
  esac
}

assert_not_contains() {
  local haystack="$1"
  local needle="$2"
  local label="$3"

  case "$haystack" in
    *"$needle"*) fail "$label: did not expect to find '$needle'" ;;
    *) ;;
  esac
}

root_dir=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
bin="$root_dir/bin/codex-worktree"

[ -x "$bin" ] || fail "bin/codex-worktree must be executable"

help_output=$("$bin" --help)
assert_contains "$help_output" "Usage:" "help output"
assert_contains "$help_output" "--name NAME" "help output"

version_output=$("$bin" --version)
[ "$version_output" = "0.1.0" ] || fail "version output was '$version_output'"

tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT

repo="$tmp_dir/demo"
mkdir "$repo"
repo=$(cd "$repo" && pwd -P)
git -C "$repo" init -q
git -C "$repo" config user.email test@example.com
git -C "$repo" config user.name "Test User"
printf 'hello\n' >"$repo/README.md"
git -C "$repo" add README.md
git -C "$repo" commit -q -m "initial"
expected_root="$repo/.codex/worktrees"

dry_output=$(cd "$repo" && "$bin" --name "Fix Auth Timeout!" --base HEAD --dry-run --yolo --model gpt-5 "fix auth")
assert_contains "$dry_output" "branch: codex/fix-auth-timeout" "dry run branch"
assert_contains "$dry_output" "path: $expected_root/fix-auth-timeout" "dry run path"
assert_contains "$dry_output" "codex command: codex --yolo --model gpt-5 fix\\ auth" "dry run forwarded args"

[ ! -e "$expected_root/fix-auth-timeout" ] || fail "dry run created a worktree"

bare_yolo_output=$(cd "$repo" && "$bin" --dry-run --yolo)
assert_contains "$bare_yolo_output" "codex command: codex --yolo" "bare --yolo forwarded args"
assert_not_contains "$bare_yolo_output" "branch: codex/yolo" "bare --yolo branch"
assert_not_contains "$bare_yolo_output" "path: $expected_root/yolo" "bare --yolo path"

fetch_dry_output=$(cd "$repo" && "$bin" --worktree --name Fetch Check --base origin/main --dry-run)
assert_contains "$fetch_dry_output" "would run: git -C" "origin base dry run"
assert_contains "$fetch_dry_output" "fetch origin" "origin base dry run"

no_fetch_dry_output=$(cd "$repo" && "$bin" --name No Fetch Check --base origin/main --no-fetch --dry-run)
assert_not_contains "$no_fetch_dry_output" "fetch origin" "no-fetch dry run"

print_path_output=$(cd "$repo" && "$bin" --name "Print Path" --base HEAD --print-path)
expected_path="$expected_root/print-path"
[ "$print_path_output" = "$expected_path" ] || fail "print path output was '$print_path_output'"
git -C "$expected_path" rev-parse --is-inside-work-tree >/dev/null ||
  fail "print-path did not create a git worktree"
exclude_file=$(git -C "$repo" rev-parse --git-path info/exclude)
case "$exclude_file" in
  /*) ;;
  *) exclude_file="$repo/$exclude_file" ;;
esac
assert_contains "$(cat "$exclude_file")" ".codex/worktrees/" "default worktree exclude"
worktree_status=$(git -C "$repo" status --porcelain -- .codex/worktrees)
[ -z "$worktree_status" ] || fail "default worktree path dirtied parent repo: $worktree_status"

reuse_output=$(cd "$repo" && "$bin" --path "$expected_path" --reuse --print-path)
[ "$reuse_output" = "$expected_path" ] || fail "reuse print path output was '$reuse_output'"

if (cd "$repo" && "$bin" --path "$expected_path" --print-path >/dev/null 2>&1); then
  fail "existing path without --reuse should fail"
fi

printf 'ok - help/version/dry-run/print-path/reuse\n'
