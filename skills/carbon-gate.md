---
name: carbon-gate
description: One-shot Gemini 4 Carbon security, PLAN.md conformance, and regression gate in the Orca Gate tab via agy before merge.
---

# Carbon Gate

Final pre-merge audit inside the **Orca Gate tab** using `agy` switched to Gemini 4 Carbon (no standalone Antigravity app required).

## 1. Switch Model

In `agy` (inside the Orca Gate tab), run:

```text
/model
```

Select **Gemini 4 Carbon**.

## 2. One-Shot Audit Prompt

Run a single prompt covering security, `PLAN.md` conformance, and regression:

```text
Audit the current branch diff against main and PLAN.md.
Check:
1. Security: secret isolation (.env*, GEMINI_API_KEY, *.key, *.pem), command injection, path traversal, auth/loopback bindings (127.0.0.1 only).
2. PLAN.md conformance: all target files, interfaces, edge cases, and test cases implemented without unapproved scope creep.
3. Regression: verify test suite and linter outputs from the worktree.

Output:
- Verdict: PASS or BLOCK
- Findings: severity-ranked list with file paths and concrete fixes (if BLOCK).
```

## 3. Merge Gate Checklist

- [ ] `git diff main...HEAD --name-only` contains no `.env*`, `GEMINI_API_KEY`, `*.key`, `*.pem`, or `credentials/`.
- [ ] All `PLAN.md` target files and interfaces match specification.
- [ ] Unit/integration tests and linters pass cleanly after final edit.
- [ ] Verdict is `PASS` before merging the Orca worktree into `main`.
