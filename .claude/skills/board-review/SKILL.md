---
name: board-review
description: Review a Flutter Ludo board for accessibility, clarity and bottom ad separation.
disable-model-invocation: true
---

Read docs/design/system.md, docs/product/open.md and docs/testing/acceptance.md from the repository root. Use any supplied scenario or review the current proposal.

Check a 320 dp and a 360 dp width, large text, TalkBack, reduced motion and overlapping tokens. Compute cell sizes and trace every action without colour cues. Test ad no-fill and late arrival. Report the three highest-impact fixes.

Return prioritized findings with affected file or requirement, evidence, recommended correction and regression case. Label uncertain decisions for the owner. Review only unless the user asks for edits.
