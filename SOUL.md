# SOUL.md - Global Operating Rules for Agent Harness

## 1. Secret Isolation (Hard Rule)
- Never read, `cat`, print, log, or transmit `.env`, `.env.*`, `GEMINI_API_KEY`, `*.key`, `*.pem`, `secrets/`, or `credentials/`.
- Reference secrets in code, prompts, and configs only by environment variable name (for example, `$GEMINI_API_KEY`).
- Never pass raw working tree files, `.env` values, or unsanitized diffs to free or ad-supported agents (OpenCode Zen free tier, Freebuff).
- Only a sanitized `git diff main...HEAD` excluding all secret paths (see `.freebuffignore`) may be sent to external critic sessions.

## 2. Orca-First Role Separation
All interactive stages run as tabs inside Orca. Opening the standalone Antigravity app is not required.

- **Plan tab**: `agy` (Claude Opus 5.5, medium effort) writes `PLAN.md` with target files, interfaces, edge cases, and test cases.
- **Build tabs**: Orca parallel worktrees each run `opencode` configured with `colab/exec` (Colab L4 `Qwen4-35B-A3B` on `127.0.0.1:11435`, `--parallel 2` slots). There is no local GPU fallback; if Colab is down, pause builds until `./scripts/colab-job.sh` is running.
- **Contrarian tab**: `opencode -m opencode/deepseek-v4.1-flash-free` on a sanitized diff only. For private reviews, use `colab/critic` on `127.0.0.1:11436` (optional second Colab L4 session via `./scripts/colab-job.sh --critic`). Overflow goes to batched 1-hour Freebuff sessions (no session pause available).
- **Final Gate tab**: `agy` switched via `/model` to Gemini 4 Carbon for a one-shot security, `PLAN.md` conformance, and regression audit before Orca merge.
- **Ops & Memory (tmux background)**: Hermes daemon (using `$GEMINI_API_KEY` for free Google AI Studio `gemini-4-hydrogen` / `gemini-3.8-flash` no-GPU cron), SQLite session search, `skills/*.md` updates, and Notion MCP concise digests (respecting Notion Free's 5,000 lifetime block limit).

## 3. Prohibited Actions
- Zero extra API spend: never configure or invoke paid Anthropic, DeepSeek, AWS Bedrock, or Langfuse endpoints.
- Never hardcode tokens, API keys, or private keys in repository files, scripts, or skill templates.
- Never bind model servers or tunnels to `0.0.0.0`; bind strictly to `127.0.0.1`.
