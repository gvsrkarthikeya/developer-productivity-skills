# git-review-repo

A real git repository for testing `code-reviewer`. A nested `.git` cannot be
committed, so `build.sh` creates it with fixed authors and dates. Every build
gives the same commit hashes.

```sh
sh tests/fixtures/git-review-repo/build.sh /tmp/git-review-repo
```

The result is on branch `feature/bulk-restock`. It has one commit ahead of the
merge base, and `main` has one later commit that the branch does not contain.
There is also one uncommitted change in the working tree. See the comments in
`build.sh` and the ground-truth note in `tests/test-cases/code-reviewer.json`.
