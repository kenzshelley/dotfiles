---
name: orchestrate-project
description: Coordinate implementation of a Notion design and linked Linear tickets through tested, reviewed PRs.
disable-model-invocation: true
---

# Orchestrate project

1. Read the supplied Notion design, linked Linear parent, sub-tickets, discussions,
   and repository guides. Honor ticket dependencies. Ask for missing input or
   consequential decisions, not routine implementation approval.
2. Parallelize independent work; give overlapping changes one owner. When Rex
   is installed, use its skill to launch implementors in interactive mode in the
   current tab's panes, not headless or one-shot mode, unless directed otherwise.
   Otherwise use available agent tools.
3. Give agents scope, ownership, acceptance criteria, and exact dependency
   commits. Verify they start. Keep a compact ticket/agent/branch/PR record and
   reliable completion notifications; recover stalled agents and handoffs.
   Never use `codex queue` for agent communication. Use collaboration tools or
   Rex worker panes and shared status files. Keep agent reports out of the user's
   prompt queue.
4. Tell each implementor to use the `implement` skill for its ticket. That skill
   owns the ticket's assignee and status, the review, and the PR. Do not add a second
   review. Tell implementors to send "Ask the user" findings and other questions to
   you, not to the user. Combine them, ask the user once, and send the answers back.
   Integrate early; reuse validation evidence and rerun checks affected by changes.
5. Use GitHub stacks for genuine PR dependencies, not independent work. Coordinate
   upstream changes and downstream refreshes in dependency order. Preserve local
   work, avoid concurrent branch updates, and verify PR bases and diffs. Restack
   after authorized merges without restarting unrelated tests or reviews.
6. These limits apply to every agent, including the orchestrator: no PR comments,
   GitHub reviews, or thread resolution without explicit permission. Opening PRs
   and editing descriptions are allowed. Report GitHub issues, PR feedback, and
   CI failures; do not automatically fix them without assignment.
7. Own completion through tested, reviewed PRs or specific user-blocking decisions.
   Confirm that ready tickets are In Review, not Done. Keep unauthorized remote inspection,
   shared-data changes, deployments, and merges separate from code preparation.
8. Report new PRs, substantive blockers, and completion only. Finish with PR links,
   dependency order, validation limits, and rollout risks. Apply `unslop`.
