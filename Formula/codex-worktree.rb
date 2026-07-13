class CodexWorktree < Formula
  desc "Create a Git worktree and launch Codex inside it"
  homepage "https://github.com/lexbryan/homebrew-codex-worktree"
  url "https://github.com/lexbryan/homebrew-codex-worktree/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"
  license :cannot_represent

  def install
    bin.install "bin/codex-worktree"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/codex-worktree --version")
  end
end
