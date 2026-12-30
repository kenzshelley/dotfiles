---
name: show-pr
description: Open a GitHub pull request in a browser pane to the right of the agent's Rex pane. Use when the user asks to show, open, or view a PR.
---

# Show PR

Run this command. Replace `PR_URL` with the full link to the pull request:

```sh
rex split -b "$REX_BLOCK" --split=right --focus=false -- terminal-browser open "PR_URL"
```

- If the user does not name a PR, use the PR from this conversation. If there is
  none, get the link for the current branch with `gh pr view --json url -q .url`.
- Run the command one time for each PR. Do not read or click the page unless the
  user asks.
