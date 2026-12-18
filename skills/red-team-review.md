---
name: red-team-review
description: 3. Critic adversarial code review in Orca using OpenCode Zen free tier, private Colab critic (:11436), or batched Freebuff sessions on sanitized diffs only.
---

# Red-Team Review (`3. Critic`)

Run an adversarial review in the **Orca Critic tab** on `git diff main...HEAD` without leaking secrets or `.env` files.

## 1. Pre-Flight Secret Check

Abort immediately if any changed file or diff hunk contains credentials:

```bash
# Check changed filenames
if git diff main...HEAD --name-only | grep -qE '(^|/)\.env|\.pem$|\.key$|\.log$|secrets/|credentials/|\.harness-state/'; then
  echo "ABORT: secret-bearing path in diff" >&2
  exit 1
fi

# Check diff content for common token patterns
if git diff main...HEAD -- . ':(exclude).env*' ':(exclude)*.pem' ':(exclude)*.key' ':(exclude)*.log' ':(exclude)secrets/**' ':(exclude)credentials/**' ':(exclude).harness-state/**' \
  | grep -qE '-----BEGIN|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{35}|ntn_[0-9A-Za-z]+|secret_[0-9A-Za-z]+|[0-9]{8,10}:[A-Za-z0-9_-]{35}|(GEMINI_API_KEY|NOTION_API_KEY|TELEGRAM_BOT_TOKEN)=.+|ghp_|sk-[A-Za-z0-9]{20,}|xox[bp]-'; then
  echo "ABORT: potential secret pattern detected in diff" >&2
  exit 1
fi
```

## 2. Primary Critic (OpenCode Zen Free Tier)

Pipe the sanitized diff to `opencode/deepseek-v4.1-flash-free`:

```bash
git diff main...HEAD -- . ':(exclude).env*' ':(exclude)*.pem' ':(exclude)*.key' ':(exclude)*.log' ':(exclude)secrets/**' ':(exclude)credentials/**' ':(exclude).harness-state/**' \
  | opencode run -m opencode/deepseek-v4.1-flash-free \
    "Perform an adversarial review of this diff. Identify bugs, unhandled edge cases, security flaws, and deviations from PLAN.md. Output severity-ranked findings (CRITICAL, HIGH, MEDIUM, LOW) with file and line references."
```

## 3. Private Critic Option (Colab L4 `:11436`)

For sensitive diffs that must stay off third-party free tiers, start the optional critic tunnel (`./scripts/colab-job.sh --critic` on `127.0.0.1:11436`) and run:

```bash
git diff main...HEAD -- . ':(exclude).env*' ':(exclude)*.pem' ':(exclude)*.key' ':(exclude)*.log' ':(exclude)secrets/**' ':(exclude)credentials/**' ':(exclude).harness-state/**' \
  | opencode run -m colab/critic \
    "Perform an adversarial review of this diff. Identify bugs, unhandled edge cases, security flaws, and deviations from PLAN.md. Output severity-ranked findings (CRITICAL, HIGH, MEDIUM, LOW) with file and line references."
```

## 4. Overflow Fallback (Batched 1-Hour Freebuff Session)

Use when OpenCode Zen is rate-limited or the diff exceeds single-pass context. Freebuff has no session pause, so queue all batches upfront in one 1-hour session:

1. Split the sanitized diff per file into `.harness-state/`:

```bash
mkdir -p .harness-state
i=0
for f in $(git diff main...HEAD --name-only -- . ':(exclude).env*' ':(exclude)*.pem' ':(exclude)*.key' ':(exclude)*.log' ':(exclude)secrets/**' ':(exclude)credentials/**' ':(exclude).harness-state/**'); do
  i=$((i + 1))
  git diff main...HEAD -- "$f" > ".harness-state/review-batch-${i}.diff"
done
```

2. Run Freebuff with `.freebuffignore` active, submitting all `.harness-state/review-batch-*.diff` files in a single batched session and collecting severity-ranked findings.
3. Delete all batch artifacts when finished:

```bash
rm -f .harness-state/review-batch-*.diff
```
