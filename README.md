# agent-harness

Zero-extra-spend multi-agent coding harness across Ghostty + tmux, Orca, Antigravity (`agy`), OpenCode v2, Hermes, Notion MCP, local Ollama (RTX 4050 6 GB VRAM), and Google Colab Pro (L4: 22.5 GB VRAM / 53 GB System RAM).

## Architecture

```text
  Antigravity (agy: Opus 5.5) --[PLAN.md]--> Orca Parallel Worktrees
                                                   |
                                                   v
  OpenCode v2 (harness/executor) ----------> LiteLLM Proxy (127.0.0.1:4000)
                                               |                  |
                        primary (Colab L4) ----+                  +---- fallback (RTX 4050)
                               v                                         v
                    SSH Tunnel (127.0.0.1:11435)              Local Ollama (127.0.0.1:11434)
                    llama-server: Qwen4-35B-A3B               qwen3-coder:8b

  Sanitized Diff (git diff main...HEAD) --> Critic: OpenCode Zen / Freebuff (1h batch)
  Pre-Merge Final Gate -------------------> Antigravity (Gemini 4 Carbon via /model)
  Ops, Cron & Memory ---------------------> Hermes -> SQLite + skills/*.md + Notion MCP
```

## Port Map

| Address | Service | Purpose |
| --- | --- | --- |
| `127.0.0.1:4000` | LiteLLM Proxy | Single OpenAI-compatible router for OpenCode and Hermes |
| `127.0.0.1:11435` | Colab L4 `llama-server` | SSH port-forwarded `Qwen4-35B-A3B` executor |
| `127.0.0.1:11434` | Local Ollama | RTX 4050 `qwen3-coder:8b` automatic fallback |

## Prerequisites

- **Linux or WSL2** (run `google-colab-cli` inside WSL2/Linux to avoid native Windows OpenSSH/termios issues).
- Terminal: Ghostty + `tmux`.
- Tools: `colab` (`google-colab-cli`), `litellm`, `opencode` (v2.x), `ollama` (with `qwen3-coder:8b`), `agy`, `hermes`, `orca`, `curl`, `ssh`, `python3`.

## Quickstart

```bash
git clone <your-repo-url> agent-harness
cd agent-harness
./bootstrap.sh
./tmux-harness.sh
```

`bootstrap.sh` marks scripts executable, symlinks `opencode.json`, `SOUL.md`, and `skills/` into `$HOME`, creates `.env` from `.env.example` if missing, ensures an `ed25519` SSH key exists, and prints a dependency checklist. Use `./bootstrap.sh --dry-run` to preview without modifying `$HOME`.

## LiteLLM Master Key

`litellm_config.yaml` reads `general_settings.master_key: os.environ/HARNESS_LITELLM_KEY`.
- `tmux-harness.sh` loads `.env` and defaults `HARNESS_LITELLM_KEY` to `sk-local-harness` before starting `litellm` on `127.0.0.1:4000`.
- If running `litellm` manually outside `tmux-harness.sh`, export `HARNESS_LITELLM_KEY` first (`export HARNESS_LITELLM_KEY=sk-local-harness`). The proxy binds strictly to loopback (`127.0.0.1`).

## Daily Workflow

1. **Plan**: In `agy` (Claude Opus 5.5, medium effort), write `PLAN.md` with target files, interfaces, edge cases, and test cases.
2. **Execute**: Spin up Orca worktrees and run OpenCode v2 (`harness/executor`). Start Colab L4 in tmux Pane 0 (`KEEP_ALIVE=0 ./scripts/colab-job.sh`, see [skills/colab-l4-boot.md](skills/colab-l4-boot.md)); requests fall back automatically to local `qwen3-coder:8b` when Colab is offline.
3. **Red-Team Review**: Run adversarial review on a secret-free diff via `opencode/deepseek-v4.1-flash-free` or batched Freebuff overflow ([skills/red-team-review.md](skills/red-team-review.md)).
4. **Carbon Gate**: Switch `agy` to Gemini 4 Carbon (`/model`) for a one-shot security, `PLAN.md` conformance, and regression audit before Orca merge ([skills/carbon-gate.md](skills/carbon-gate.md)).
5. **Ops & Memory**: Use Hermes for scheduled runs, SQLite session search, `skills/*.md` updates, and concise Notion MCP digests ([skills/notion-digest.md](skills/notion-digest.md)).

## Scheduled GPU Cron Example

`scripts/colab-job.sh` accepts a command after `--` or as positional arguments, boots the L4 VM, runs the job, and tears down the VM on exit:

```cron
# Nightly 02:00 batch refactor/test run on Colab L4 with automatic VM teardown
0 2 * * * cd $HOME/agent-harness && ./scripts/colab-job.sh opencode run -m harness/executor "Run nightly test and lint sweep" >> $HOME/.harness/cron.log 2>&1
```

Hermes cron can invoke `./scripts/colab-job.sh <command>` directly with `KEEP_ALIVE=0` to ensure zero idle GPU burn.

## Secret Isolation

- `.gitignore` and `.freebuffignore` exclude `.env`, `.env.*` (`.gitignore` keeps `!.env.example`), `*.pem`, `*.key`, `*.log`, `secrets/`, `credentials/`, and `.harness-state/`.
- `SOUL.md` forbids reading, printing, or sending secret files; only sanitized `git diff main...HEAD` output is permitted in free/ad-supported critic sessions.

## Troubleshooting

- **Colab session fails to tunnel**: Verify `~/.ssh/id_ed25519` exists (`./bootstrap.sh`) and `colab sessions` lists `harness-l4`.
- **Port 11435 already in use**: Stop any stale SSH tunnel or previous `colab-job.sh` process before re-running.
- **LiteLLM returns 401**: Ensure `HARNESS_LITELLM_KEY` is exported in the shell running `opencode` and matches the key in the LiteLLM pane.
