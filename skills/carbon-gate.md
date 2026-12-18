---
name: carbon-gate
description: 4. Merge Gate one-shot Gemini 4 Carbon security, PLAN.md conformance, and regression audit in Orca via agy before merge.
---

# Carbon Gate (`4. Merge Gate`)

Final pre-merge audit inside the **Orca Merge Gate tab** using `agy` switched to Gemini 4 Carbon (no standalone Antigravity app required).

## 1. Switch Model

In `agy` (inside the Orca Merge Gate tab), run:

```text
/model
```

Select **Gemini 4 Carbon**.

## 2. One-Shot Audit Prompt

Run a single prompt covering security, `PLAN.md` conformance, visual sign-off (if UI changed), and regression:

```text
Audit the current branch diff against main and PLAN.md.
Check:
1. Security: secret isolation (.env*, GEMINI_API_KEY, NOTION_API_KEY, TELEGRAM_BOT_TOKEN, *.key, *.pem), command injection, path traversal, loopback-only bindings (127.0.0.1 only).
2. PLAN.md conformance: all target files, interfaces, edge cases, and test cases implemented without unapproved scope creep.
3. Design sign-off (if UI files changed): verify 2b. Designer visual audit passed.
4. Regression: verify test suite and linter outputs from the worktree.

Output:
- Verdict: PASS or BLOCK
- Findings: severity-ranked list with file paths and concrete fixes (if BLOCK).
```

## 3. Merge Gate Checklist

- [ ] `git diff main...HEAD --name-only` contains no `.env*`, `*.key`, `*.pem`, `*.log`, `secrets/`, `credentials/`, or `.harness-state/`.
- [ ] All `PLAN.md` target files and interfaces match specification.
- [ ] UI changes (if any) passed `2b. Designer` visual audit (`skills/frontend-design.md`).
- [ ] Unit/integration tests and linters pass cleanly after final edit.
- [ ] Verdict is `PASS` before merging the Orca worktree into `main`.
