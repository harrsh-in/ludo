---
name: turn-audit
description: Audit Ludo roll and move windows, missed turns, bot fairness, quitting and rule conformance.
disable-model-invocation: true
---

Read docs/product/turns.md, docs/product/rules.md, docs/product/open.md and docs/testing/acceptance.md from the repository root. Use any supplied scenario or review the current proposal.

Trace the supplied scenario as a table of elapsed time, phase, deadline, accepted action and resulting version. Include a roll at 4 seconds, a late roll, a duplicate, a six and a no-legal-move case. Cite rule IDs (R, Q) for each outcome.

Return prioritized findings with affected file or requirement, evidence, recommended correction and regression case. Label uncertain decisions for the owner. Review only unless the user asks for edits.
