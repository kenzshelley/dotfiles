---
name: self-review
description: Review a code change for ticket fit, correctness, architecture, repository standards, unnecessary validation, test value, and simplicity before a pull request opens. Use after implementing a change, or when the user asks for a self-review.
---

# Self-review

Review the full change against its merge base, including uncommitted and new files.
Report findings only. The agent that asked for the review makes the fixes.

## Choose the reviewer

- **Small change:** a few files and no new design. Read the diff again yourself and
  use the checklist.
- **Larger change:** new modules or interfaces, data model changes, or
  security-sensitive code. Use one fresh agent for the full checklist. Do not use
  one agent for each check. If you cannot start an agent, do the review yourself
  and say so.

Give the fresh agent this checklist, the diff command, the ticket text, the paths of
the standards files, and a short note on what changed. Do not include your reasons
for the design. Tell it to read the changed files and their direct callers, not the
full repository, and not to edit files. Run the tests at the same time.

## Checklist

Do the checks in this order.

1. **Ticket fit.** Does the change do all that the ticket asks, and nothing extra?
   Skip this check if there is no ticket or written request.
2. **Correctness.** Look for wrong logic, missed edge cases, unhandled errors, race
   conditions, security problems, and broken callers. Give the input or state that
   causes each failure.
3. **Architecture.** Read the `codebase-design` skill for its principles. Is the code
   easy to understand? Does each module have one clear purpose and a small interface?
   - Flag hardcoded one-off cases that belong in data, configuration, or a general
     rule.
   - Suggest a class when state and the behavior that uses it are spread out, or when
     the same group of values moves together. Do not suggest one for stateless logic.
   - Suggest an abstraction only if it makes the current code clearer or removes real
     duplication. Do not design for possible future needs.
4. **Repository standards.** Read `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`, and
   similar files that apply to the changed paths. Compare with nearby code. Cite the
   rule for each finding. Skip what formatters and linters already check.
5. **Unnecessary validation.** Flag checks, fallbacks, and error handling that the
   ticket did not ask for and that guard against a state that cannot occur. Examples
   are null checks on required values, checks that types or the framework already
   make, the same check in more than one layer, and `try` blocks that hide errors.
   Keep validation where untrusted data enters the system, such as user input and
   external API responses. Keep authentication, authorization, and other security
   checks.
6. **Useful tests.** For each test, name a realistic bug in this code that would make
   it fail. If you cannot, flag the test for removal.
   - Flag tests of the language, framework, or library; tests of simple getters,
     constructors, or constants; tests that only check that a mock was called; tests
     that repeat the implementation; and tests that duplicate other tests.
   - Flag missing tests for the ticket's main behavior, its important edge cases, and
     any bug that this change fixes. Do not ask for tests only to increase coverage.
7. **Simplicity.** Look for dead code, duplication, needless nesting, unclear names,
   wrappers that only pass calls through, and code that an existing helper replaces.
   Behavior must stay the same.

## Report

Report only problems that this change adds or makes worse. Confirm each one in the
code. Leave out style preferences. If there are no findings, say so.

For each finding, give the file and line, the problem, why it matters, and a suggested
fix. Put each finding in one group:

- **Fix now:** clear problems with a contained fix.
- **Ask the user:** changes to the overall design, scope, or public interfaces.
