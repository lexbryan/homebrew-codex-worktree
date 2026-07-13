#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  ./install.sh [--prefix PREFIX]

Environment:
  PREFIX   Install prefix. Defaults to /usr/local when writable, otherwise ~/.local.
  BINDIR   Override the exact bin directory. Defaults to PREFIX/bin.
EOF
}

die() {
  printf 'install.sh: %s\n' "$*" >&2
  exit 1
}

prefix="${PREFIX:-}"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --help)
      usage
      exit 0
      ;;
    --prefix)
      [ "$#" -ge 2 ] || die "--prefix requires a value"
      prefix="$2"
      shift 2
      ;;
    --prefix=*)
      prefix="${1#*=}"
      [ -n "$prefix" ] || die "--prefix requires a value"
      shift
      ;;
    *)
      die "unknown option: $1"
      ;;
  esac
done

script_dir=$(CDPATH= cd "$(dirname "$0")" && pwd)

if [ -z "$prefix" ]; then
  if [ -d /usr/local/bin ] && [ -w /usr/local/bin ]; then
    prefix=/usr/local
  else
    prefix="$HOME/.local"
  fi
fi

bindir="${BINDIR:-$prefix/bin}"
mkdir -p "$bindir"
install -m 0755 "$script_dir/bin/codex-worktree" "$bindir/codex-worktree"

printf 'Installed codex-worktree to %s/codex-worktree\n' "$bindir"
case ":$PATH:" in
  *":$bindir:"*) ;;
  *) printf 'Add %s to PATH if your shell cannot find codex-worktree.\n' "$bindir" ;;
esac

resolved_command=$(command -v codex-worktree 2>/dev/null || true)
installed_command="$bindir/codex-worktree"
if [ -n "$resolved_command" ] && [ "$resolved_command" != "$installed_command" ]; then
  printf 'Warning: your PATH resolves codex-worktree to %s before %s.\n' "$resolved_command" "$installed_command" >&2
fi
