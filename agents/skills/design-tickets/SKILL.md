---
name: design-tickets
description: Turn a Notion design into a Linear parent ticket and implementation sub-issues, then link the parent ticket back to the design.
---

# Design tickets

1. Fetch the design and its database schema through the connected Notion tools.
   Use the design's Ticket field to find existing work before creating duplicates.
   Follow the repository's issue-tracker conventions; default to Development and
   Backlog when none are specified. Use the project named by the user or design.
2. Break the design into focused implementation tasks with acceptance criteria
   and relevant validation. Include backfill, integration validation, and legacy
   cleanup when needed. Keep scope proportional and identify unresolved decisions.
3. Always show the proposed task breakdown and dependencies before creating
   tickets. Wait for the user's approval. If they already approved that breakdown
   in this conversation, proceed without asking again.
4. Create or update a parent ticket linking to the design, then native sub-issues
   in the same team/project. Link the design in each child and add native blocking
   dependencies. Each implementation task owns its focused tests and required
   generated files; cleanup follows caller migration and validation.
5. Set the Notion design's Ticket URL property to the parent ticket's URL.
   Preserve other properties and sharing settings.

Apply `unslop` and keep ticket text concise. Preserve the design's scope and
distinguish proposals from decisions. Ticket creation does not authorize code
changes. If a write fails ambiguously, check for existing records before retrying.

Return clickable links to the parent, sub-issues, and design, and report any
unfinished writes.
