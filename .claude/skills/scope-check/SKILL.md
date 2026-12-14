---
name: scope-check
description: Check a change against confirmed v1.x scope and decisions.
disable-model-invocation: true
---

Read docs/product/brief.md, docs/product/open.md and docs/testing/acceptance.md from the repository root. Use any supplied scenario or review the current proposal.

Run node .claude/hooks/check.cjs, inspect the change list and map every P requirement to evidence, compare Serena memories under decisions/ with docs/product/brief.md. Flag unapproved services, ad placements, rules or leaderboards. Report checks that remain manual.

Return prioritized findings with affected file or requirement, evidence, recommended correction and regression case. Label uncertain decisions for the owner. Review only unless the user asks for edits.
