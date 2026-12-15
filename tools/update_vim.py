"""Stage a pristine Vim snapshot from an already fetched Git revision."""

import argparse
from pathlib import Path
import subprocess


ROOT = Path(__file__).resolve().parents[1]


def git(*args, data=None):
    return subprocess.check_output(
        ["git", *args], cwd=ROOT, input=data
    ).decode("utf-8").strip()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("revision", help="Vim commit, tag or remote branch")
    args = parser.parse_args()

    commit = git("rev-parse", "--verify", "--end-of-options", args.revision + "^{commit}")
    tree = git("rev-parse", commit + "^{tree}")
    for path in ("src/Make_mvc.mak", "src/version.c", "runtime/defaults.vim"):
        if not git("ls-tree", tree, "--", path):
            parser.error(f"{commit} is missing {path}")
    if git("status", "--porcelain", "--ignored", "--", "upstream"):
        parser.error("Resolve local changes or extra files under upstream/ first")

    # Wrap the original Git tree, preserving file modes, blobs and deletions.
    # The pathspec keeps all integration files and unrelated staged edits intact.
    snapshot = tree
    for name in ("vim", "upstream"):
        entry = f"040000 tree {snapshot}\t{name}\n"
        snapshot = git("mktree", data=entry.encode("ascii"))
    git("restore", "--source=" + snapshot, "--staged", "--worktree", "--", "upstream/vim")
    index = git("write-tree", "--prefix=upstream/vim/")
    if index != tree:
        raise RuntimeError(f"Staged tree {index} differs from {tree}")
    (ROOT / "upstream/REVISION").write_bytes((commit + "\n").encode("ascii"))
    git("add", "--", "upstream/REVISION")
    print(f"Verified upstream/vim at {commit}. Review git diff --cached before committing.")


if __name__ == "__main__":
    main()
