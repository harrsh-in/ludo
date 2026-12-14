---
name: recovery-review
description: Review reconnects, game abandonment, stale events and durable multiplayer state.
disable-model-invocation: true
---

Read docs/architecture/recovery.md, docs/product/turns.md, docs/product/open.md and docs/testing/acceptance.md from the repository root. Use any supplied scenario or review the current proposal.

Trace join, accepted roll, lost ACK, reconnect, stale move and process restart. Identify the actor, durable state and replay outcome at each step. Distinguish leaving from losing connectivity. Check creator loss and an all-absent room.

Return prioritized findings with affected file or requirement, evidence, recommended correction and regression case. Label uncertain decisions for the owner. Review only unless the user asks for edits.
