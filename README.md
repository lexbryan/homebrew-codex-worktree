# codex-worktree

`codex-worktree` creates a Git worktree, then launches the real `codex` command from inside it. It is meant to feel like a lightweight `codex --worktree` wrapper while keeping all non-wrapper arguments available to Codex.

## Requirements

- macOS or Linux
- Bash 4 or newer (the wrapper uses `printf '%q'` and arrays, so `sh`/`dash`/BusyBox `ash` will not work)
- Git
- `codex` on your `PATH`, or `CODEX_WORKTREE_CODEX_BIN` pointing at it

Verified on macOS and on Ubuntu (bash 5.3, git 2.53, GNU sed 4.9).

## Install

Initial Homebrew install before the `v0.1.0` release tarball exists:

```sh
brew install --HEAD lexbryan/codex-worktree/codex-worktree
```

Stable Homebrew install after `v0.1.0` is tagged and the formula has a stable `url` and `sha256`:

```sh
brew tap lexbryan/codex-worktree
brew install codex-worktree
```

Local install:

```sh
./install.sh
```

Install somewhere specific:

```sh
./install.sh --prefix "$HOME/.local"
PREFIX=/usr/local ./install.sh
```

Manual install:

```sh
install -m 0755 bin/codex-worktree /usr/local/bin/codex-worktree
```

## Usage

```sh
codex-worktree
codex-worktree --yolo
codex-worktree --base origin/main
codex-worktree --name fix-auth-timeout
codex-worktree --dry-run --model gpt-5 "fix the failing auth test"
```

Wrapper options:

```text
--help             Show help.
--version          Print the wrapper version.
--worktree         No-op compatibility flag for codex --worktree shims.
--name NAME        Human-friendly name used to derive the default slug.
--base REF         Base ref for new branches. Defaults to HEAD.
--branch BRANCH    Branch to create, or an existing branch to check out.
--root DIR         Directory that will contain worktrees. Defaults to .codex/worktrees.
--path DIR         Exact worktree path. Overrides --root.
--reuse            Reuse an existing worktree path instead of refusing it.
--no-fetch         Do not fetch before using an origin/... base ref.
--dry-run          Print what would happen without changing files.
--print-path       Create/reuse the worktree, print its path, and exit.
```

Everything else is forwarded unchanged to `codex`, including `--yolo`, `--model`, and prompts.

## Behavior

By default, run it from inside a Git repository:

- Base ref: `HEAD`
- Slug: `--name` slugified, otherwise a timestamp like `20260713-143000`
- Branch: `codex/<slug>`, unless `--branch` is provided
- Worktree path: `.codex/worktrees/<slug>`, unless `--root` or `--path` is provided
- Fetch: runs `git fetch origin` when `--base` looks like `origin/...`, unless `--no-fetch` is set

If the chosen path already exists, the command refuses to continue unless `--reuse` is set. When `--branch` names an existing local branch, the wrapper checks out that branch into the new worktree; otherwise it creates the branch from `--base`.

When using the default path, the wrapper adds `.codex/worktrees/` to the repository's local `.git/info/exclude` file so the main checkout does not show Codex worktrees as untracked files.

Relative `--root` and `--path` values are resolved from the directory where you invoked `codex-worktree`.

## Safety Notes

`codex-worktree --yolo` forwards `--yolo` to Codex. The worktree keeps repository file edits separate from your current checkout, but it is not a security sandbox. Codex can still run commands, access credentials available to your shell, write outside the worktree if instructed or tooled to do so, and modify global configuration. Use `--dry-run` first when you want to inspect the branch and path that will be used.

## Cleanup

List worktrees:

```sh
git worktree list
```

Remove a worktree:

```sh
git worktree remove .codex/worktrees/fix-auth-timeout
```

Delete the branch when done:

```sh
git branch -D codex/fix-auth-timeout
```

Clean stale worktree metadata:

```sh
git worktree prune
```

## Optional `codex --worktree` Shim

Add this shell function to your shell profile if you want `codex --worktree ...` to call the wrapper:

```sh
codex() {
  if [ "${1:-}" = "--worktree" ]; then
    shift
    command codex-worktree "$@"
  else
    command codex "$@"
  fi
}
```

Examples after adding the shim:

```sh
codex --worktree
codex --worktree --yolo
codex --worktree --name fix-auth-timeout
```

## Homebrew Publishing

This is a single repository that is both the source repository and Homebrew tap: `lexbryan/homebrew-codex-worktree`.

Before `v0.1.0` is tagged, users must install the HEAD-only formula:

```sh
brew install --HEAD lexbryan/codex-worktree/codex-worktree
```

Publish flow for this repository:

Create the GitHub repository `lexbryan/homebrew-codex-worktree`, then add the remote and push:

```sh
git remote add origin git@github.com:lexbryan/homebrew-codex-worktree.git
git push -u origin main
```

Tag `v0.1.0` when ready to publish a stable formula:

```sh
git tag v0.1.0
git push origin v0.1.0
```

Compute the release tarball SHA:

```sh
curl -L https://github.com/lexbryan/homebrew-codex-worktree/archive/refs/tags/v0.1.0.tar.gz | shasum -a 256
```

Then update the formula SHA and push the formula change:

```ruby
homepage "https://github.com/lexbryan/homebrew-codex-worktree"
url "https://github.com/lexbryan/homebrew-codex-worktree/archive/refs/tags/v0.1.0.tar.gz"
sha256 "<64-char sha256>"
head "https://github.com/lexbryan/homebrew-codex-worktree.git", branch: "main"
```

```sh
git add Formula/codex-worktree.rb
git commit -m "Update formula sha256 for v0.1.0"
git push
```

After that stable formula update is pushed, users can install without `--HEAD`:

```sh
brew tap lexbryan/codex-worktree
brew install codex-worktree
```

## Development

Run the lightweight shell tests:

```sh
test/run.sh
```

The tests are portable and pass on both macOS and Linux. Homebrew on Linux can install the formula too, since it only copies `bin/codex-worktree` into place.
