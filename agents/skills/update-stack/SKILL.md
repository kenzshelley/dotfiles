---
name: update-stack
description: Update an existing stacked PR, rebase dependent local branches, and publish the linear stack with gh stack. Supports branches checked out in separate worktrees.
---

# Update a stack

Use `gh stack` for restacking and publishing. Keep routine updates in one agent
with focused validation.

1. Inspect branch heads, PR bases, worktree status, and `gh stack view`.
   Preserve existing edits. If the remote stack lacks local tracking, import it
   with `gh stack checkout <PR-URL>` from the relevant worktree.
2. Make the requested change on its existing branch, run relevant checks, and
   commit the change. Avoid expanding a follow-up into unrelated fixes or reviews.
3. From the changed branch, run `gh stack rebase --upstack --no-trunk`.
   This updates dependent local branches, including branches checked out in other
   worktrees. Affected worktrees must be clean and free of unfinished Git operations.
   Include trunk updates only when requested. Resolve conflicts before continuing
   with `gh stack rebase --continue`.
4. Verify the local stack remains linear, then run `gh stack submit` once to push
   and update existing PR base targets and the GitHub stack.
5. Verify remote branch heads, PR bases, and stack order before reporting success.

`gh stack submit` is one stack submission, not an atomic push. If it fails,
inspect remote state before retrying. If an atomic push is required, explain that
limitation and use an explicit atomic Git push instead. Fall back to manual
rebases only for a concrete tool limitation, and explain why.
