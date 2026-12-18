---
name: notion-digest
description: Concise <=15-block ADR and milestone digest template for Notion MCP to stay within Notion Free's 5,000-block limit.
---

# Notion Digest

Keep Notion MCP writes strictly under **15 blocks per digest** to preserve Notion Free's 5,000 lifetime block limit.

## Rules

- Write one digest per completed milestone or ADR; never stream raw logs, full diffs, or per-commit chatter.
- Count all blocks (headings, paragraphs, bullets, code blocks, callouts) before calling Notion MCP; abort and trim if total > 15.
- Never include secret values, tokens, or `.env` contents.

## Template (12 Blocks Max)

```markdown
# [YYYY-MM-DD] <Milestone or ADR Title>

**Status:** Accepted | Completed | Superseded
**Branch / PR:** `<branch-name>`

## Decision & Scope
- <1-2 sentence summary of what changed and why.>

## Context
- <Key constraint, port/model choice, or trade-off.>

## Consequences
- <Operational impact, follow-up, or fallback behavior.>

## Links
- `PLAN.md` | `SOUL.md` | `<commit-sha>`
```

## Block Budget Check

| Section | Max Blocks |
| --- | --- |
| Title (H1) + Metadata | 3 |
| Decision & Scope (H2 + 1-2 bullets) | 3 |
| Context (H2 + 1 bullet) | 2 |
| Consequences (H2 + 1 bullet) | 2 |
| Links (H2 + 1 bullet) | 2 |
| **Total** | **12 (<= 15 limit)** |
