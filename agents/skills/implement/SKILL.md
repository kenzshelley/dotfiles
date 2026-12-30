---
name: implement
description: Implement a task, usually a Linear ticket, and open a pull request for it. Keeps the ticket's assignee and status current. Use when the user asks to implement, build, or work on a ticket or task.
---

# Implement

If the task has no Linear ticket, skip the ticket steps. Do not create a ticket
unless the user asks.

1. Read the ticket, its comments, and any linked design or parent ticket. If the
   ticket is assigned to another person or is already complete, ask before you
   continue.
2. Before you write code, assign the ticket to the user and set its status to
   In Progress.
3. Implement the task and run the relevant checks. Do not add validation or tests
   that the `self-review` skill would flag as unnecessary.
4. Use the `self-review` skill. Fix the "Fix now" findings and run the affected checks
   again. Do one review round only.
5. Open a pull request. Do not wait for answers to the "Ask the user" findings. If the
   pull request completes the ticket, put `Closes TICKET-ID` in the description. If
   work remains after the merge, use `Part of TICKET-ID` so that the merge does not
   close the ticket.
6. After the pull request is open, set the ticket status to In Review.
7. Report the links to the pull request and the ticket. Then ask the user about the
   "Ask the user" findings. Push any changes that they approve to the same pull
   request.

If an orchestrator assigned the task, send your questions, findings, and links to the
orchestrator instead of the user.

If you stop before the pull request is open, leave the ticket In Progress and report
what remains.
