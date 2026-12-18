# SOUL.md - Global Operating Rules for Agent Harness

## 1. Secret Isolation (Hard Rule)
- Never commit, read, `cat`, print, log, or transmit `.env`, `.env.*`, `*.pem`, `*.key`, `*.log`, `secrets/`, `credentials/`, or `.harness-state/`.
- Reference secrets in code, prompts, and configs only by environment variable name (for example, `$GEMINI_API_KEY`, `$NOTION_API_KEY`, `$TELEGRAM_BOT_TOKEN`, `$TELEGRAM_CHAT_ID`).
- Never pass raw working tree files, `.env` values, or unsanitized diffs to external or free tiers (OpenCode Zen, Freebuff, Google AI Studio) or outbound search queries.
- Only a sanitized `git diff main...HEAD` excluding all secret paths (see `.freebuffignore`) may be sent to critic runs.

## 2. 100% Inside-Orca 6-Agent Roster
All interactive stages run as tabs inside Orca on Ubuntu (WSL2). Opening the standalone Antigravity app is not required.

- **0. Searcher**: OpenCode v2 (`opencode/deepseek-v4.1-flash-free`) using `skills/web-searcher.md` + `skills/external/last30days` for on-demand, read-only 30-day technical and community research.
- **1. Planner**: Antigravity CLI (`agy`, Claude Opus 5.5 medium effort) using `skills/external/superpowers` + `skills/external/mattpocock` -> writes `PLAN.md` (target files, interfaces, edge cases, test cases).
- **2a. Builder**: OpenCode v2 (`colab/exec` on `127.0.0.1:11435`, `--ctx-size 65536 --parallel 2`) in parallel Orca worktrees using `skills/external/superpowers` + `skills/external/mattpocock`. There are zero local models; if Colab L4 is offline, pause builds until `./scripts/colab-job.sh` is running.
- **2b. Designer**: Antigravity CLI (`agy`, Claude Sonnet 5.5 for UI/UX authoring; `/model` -> Gemini 4 Carbon for visual audits) using `skills/frontend-design.md` + `skills/external/mengto-design`.
- **3. Critic**: OpenCode v2 (`opencode/deepseek-v4.1-flash-free`, Freebuff 1-hour batch overflow, or `127.0.0.1:11436` private Colab `colab/critic` via `./scripts/colab-job.sh --critic`) using `skills/red-team-review.md`.
- **4. Merge Gate**: Antigravity CLI (`agy`, `/model` -> Gemini 4 Carbon) using `skills/carbon-gate.md` for one-shot security, `PLAN.md` conformance, and regression verification before Orca merge.

## 3. Background Ops & Budget Caps
- **Colab Pro L4 GPU Target (<= 120 CU/month):** Always run with `KEEP_ALIVE=0` so `scripts/colab-job.sh` tears down the VM on exit. Never leave idle Colab runtimes open.
- **Hermes Daemon (tmux background, GCP Credit-Backed):** Uses `gemini-3.5-flash-lite` via `$GEMINI_API_KEY` (targeting ~INR 100-400/month under a INR 1,000/month credit cap) for automated cron schedules, self-updating `skills/*.md` (symlinked via `~/.hermes/skills`), Notion MCP digests (`<= 15` blocks per entry), and Telegram notifications.
- **Zero Local Models:** All GPU inference runs exclusively on ephemeral Google Colab Pro L4; do not run local inference servers.
- **Loopback Only:** Bind all tunneled endpoints strictly to `127.0.0.1` (`:11435`, `:11436`), never `0.0.0.0`.
