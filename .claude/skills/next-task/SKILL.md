---
name: next-task
description: Pick the next ready task from the delivery board, resolve doubts with the owner, implement and verify it, then mark it done.
disable-model-invocation: true
argument-hint: "[task-id]"
---

Work one task from docs/plan/board.md.

1. Choose the task. Use `$ARGUMENTS` if it names a task ID. Otherwise take the first `todo` row whose dependencies are all `done`. If none is ready, list the blocked tasks with what the owner must provide, and stop.
2. Read only what the task needs: its acceptance cases in docs/testing/acceptance.md, the docs those cases rely on, and the matching Serena memories under `decisions/`.
3. Before any code, list your doubts. Ask the owner, with a recommendation, about anything uncertain and anything touching identity, data retention, ads, new services or costs. Decide gameplay details the docs leave open yourself, by the basic Ludo everyone knows and with bots that feel like a careful person, and record them as in step 7. Ask the owner only to change a confirmed rule or add a variation. Decide minor reversible details yourself and mention them in the report.
4. Set the task to `doing`. Implement this task. Do not start other board tasks, but fix any bug or stale text you find anywhere in the project right away and list it in the report.
5. Verify. Run the tests covering the task's acceptance cases, the repository test and lint commands from CLAUDE.md, and `node .claude/hooks/check.cjs`.
6. Update the board in the same change:
   - Verified: `done`.
   - Waiting on the owner: `blocked`, plus a row under "Waiting on the owner" saying what is needed.
   - Unfinished for another reason: back to `todo`, and explain why in the report.
7. When the owner decides something, or you settle a gameplay detail under step 3, overwrite the matching Serena memory and add a decision log entry.
8. Report the task ID, the changes, the verification output and the next ready task. Do not start the next task. Do not commit.
