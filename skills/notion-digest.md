---
name: notion-digest
description: Concise <=15-block ADR and milestone digest template for Hermes (gemini-3.5-flash-lite) + Notion MCP and compact Telegram alerts.
---

# Notion Digest & Telegram Alerts

Keep Notion MCP writes strictly under **15 blocks per digest** to preserve Notion Free's 5,000 lifetime block limit, and run Hermes on `gemini-3.5-flash-lite` to keep GCP credit burn around INR 100-400/month (under the INR 1,000/month cap).

## Rules

- Write one digest per completed milestone or ADR; never stream raw logs, full diffs, or per-commit chatter.
- Count all blocks (headings, paragraphs, bullets, code blocks, callouts) before calling Notion MCP; abort and trim if total > 15.
- Never include secret values, tokens (`GEMINI_API_KEY`, `NOTION_API_KEY`, `TELEGRAM_BOT_TOKEN`), or `.env` contents in Notion or Telegram messages.

## Notion Template (12 Blocks Max)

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

## Telegram Notification Format

Send only a short status line via `$TELEGRAM_BOT_TOKEN` / `$TELEGRAM_CHAT_ID`:

```text
[agent-harness] <milestone-title> (<branch-name>) -> Merge Gate PASS. Digest saved to Notion.
```
