---
name: web-searcher
description: 0. Searcher workflow using OpenCode v2 (opencode/deepseek-v4.1-flash-free) and skills/external/last30days for on-demand 30-day intelligence.
---

# Web Searcher (`0. Searcher`)

On-demand, read-only research agent running inside Orca via OpenCode v2 (`opencode/deepseek-v4.1-flash-free`) and `skills/external/last30days` (`mvanhorn/last30days-skill`).

## 1. When to Invoke

Use `0. Searcher` before `1. Planner` writes `PLAN.md` or when `2a. Builder` hits a recent library regression, breaking API change, or benchmark question from the last 30 days.

In OpenCode inside Orca:

```text
/search30 <sanitized technical topic or library version>
```

Or invoke directly:

```bash
opencode run -m opencode/deepseek-v4.1-flash-free --agent searcher \
  "Use skills/external/last30days to research recent (last 30 days) releases, issues, and workarounds for <topic>. Return a <=40-line cited brief."
```

## 2. Outbound Query Sanitization (Mandatory)

Before sending any search query:
- Strip all `.env*` values, `GEMINI_API_KEY`, `NOTION_API_KEY`, `TELEGRAM_BOT_TOKEN`, private hostnames, and local file paths.
- Never paste proprietary source code into external queries; formulate generic technical terms only.
- Use zero-config public sources (Hacker News, Reddit public JSON, GitHub, Polymarket, public web) so search remains `$0` extra spend.

## 3. Output Format (`<= 40` lines)

- **Summary:** 2-3 sentence synthesis of current findings.
- **Key Signals (Last 30 Days):** Bullet list with concrete versions, dates, and regressions.
- **Impact on `PLAN.md` / Build:** Actionable constraints or workarounds for `1. Planner` and `2a. Builder`.
- **Sources:** Cited URLs or thread references.
