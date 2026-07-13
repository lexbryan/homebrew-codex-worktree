class CodexWorktree < Formula
  desc "Create a Git worktree and launch Codex inside it"
  homepage "https://github.com/lexbryan/homebrew-codex-worktree"
  license :cannot_represent
  head "https://github.com/lexbryan/homebrew-codex-worktree.git", branch: "main"

  def install
    bin.install "bin/codex-worktree"
  end

  test do
    assert_match "0.1.0", shell_output("#{bin}/codex-worktree --version")
  end
end
