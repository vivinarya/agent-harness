# agent-harness

![Orca](https://img.shields.io/badge/Orchestration-Orca-000000)
![OpenCode](https://img.shields.io/badge/Execution-OpenCode%20v2-3776AB)
![llama-server](https://img.shields.io/badge/Inference-llama--server-F74C00)
![Google Models](https://img.shields.io/badge/Models-Google%20Models-4285F4)

Zero-extra-spend, 100% inside-Orca multi-agent coding harness across Ghostty + tmux, Orca, Antigravity (`agy`), OpenCode v2, Hermes, Notion MCP, remote `llama-server`, and Google Models.

## Table of Contents

- [Key Features](#key-features)
- [Architecture Overview](#architecture-overview)
- [Execution Flow](#execution-flow)
- [Port Map](#port-map)
- [Prerequisites](#prerequisites)
- [Quickstart](#quickstart)
- [Daily Workflow (Inside Orca)](#daily-workflow-inside-orca)
- [Scheduled Cron Examples](#scheduled-cron-examples)
- [Secret Isolation](#secret-isolation)
- [Troubleshooting](#troubleshooting)

## Key Features

- **100% Inside-Orca Workflow:** Plan, Build, Contrarian Critic, and Final Merge Gate all run as tabs inside Orca.
- **Zero Laptop GPU:** Remote `llama-server` (`Qwen4-35B-A3B`) over SSH port forwarding (`127.0.0.1:11435`) with `--parallel 2` concurrent slots (`32768` context per slot).
- **Google Models & Free Cloud Tiers:** `agy` (Opus 5.5 for planning, Gemini 4 Carbon for final gate), `opencode/deepseek-v4.1-flash-free` for adversarial review, and Gemini (`gemini-4-hydrogen` / `gemini-3.8-flash`) for Hermes no-GPU cron.
- **Strict Secret Isolation:** Hard `.gitignore` and `.freebuffignore` exclusions plus `SOUL.md` rules ensure `.env`, `GEMINI_API_KEY`, and credentials are never read, printed, or sent to free/ad-supported tiers.
- **Lightweight Project Memory:** Hermes daemon with SQLite session search, `skills/*.md` updates, and `<=15`-block Notion MCP digests.

## Architecture Overview

```mermaid
flowchart TD
    subgraph L1["1. Context & Guardrails"]
        SOUL["SOUL.md<br/>.env isolation & secret rules"]
        SKILLS["Skill Library<br/>skills/*.md workflows"]
        NOTION["Notion MCP<br/>Short ADRs & project memory"]
    end

    subgraph L2["2. Orca Orchestration (Interactive)"]
        PLAN["1. Plan<br/>agy / Opus 5.5 -> PLAN.md"]
        BUILD["2. Build<br/>OpenCode v2 parallel worktrees"]
        CRITIC["3. Critic<br/>DeepSeek Free / sanitized diff"]
        GATE["4. Merge Gate<br/>agy / Carbon final audit"]
    end

    subgraph L3["3. Background Daemon (Ghostty + tmux)"]
        BRIDGE["SSH Tunnel Bridge<br/>127.0.0.1:11435 / :11436"]
        HERMES["Hermes Daemon<br/>Cron + SQLite + Notion sync"]
    end

    subgraph L4["4. Remote Inference (Zero Laptop GPU)"]
        LLAMA["llama-server<br/>Qwen4-35B-A3B (--parallel 2)"]
        GMOD["Google Models<br/>Opus 5.5 / Carbon (Plan & Gate)"]
        FREE["Free Cloud Tiers<br/>DeepSeek / Hydrogen (Critic & Cron)"]
    end

    L1 --> L2
    L2 --> L3
    BRIDGE --> LLAMA
    L2 --> GMOD
    HERMES --> FREE
```

```text
agent-harness/
|-- .env.example              # Non-secret default configuration template
|-- .gitignore                # Excludes .env*, *.key, *.pem, secrets/, .harness-state/
|-- .freebuffignore           # Hard isolation for free/ad-supported critic sessions
|-- SOUL.md                   # Global secret isolation & Orca-first role rules
|-- bootstrap.sh              # Symlinks configs, checks deps, ensures ed25519 key
|-- tmux-harness.sh           # 2-pane background daemon (tunnel bridge + hermes)
|-- opencode.json             # OpenCode v2 config (llama-server :11435 / :11436 + Zen)
|-- scripts/
|   |-- colab_boot.py         # Remote llama-server CUDA build & parallel-slot launcher
|   `-- colab-job.sh          # SSH tunnel lifecycle, --critic mode, auto-teardown
`-- skills/
    |-- red-team-review.md    # Sanitized diff adversarial review + Freebuff batching
    |-- carbon-gate.md        # One-shot Gemini 4 Carbon pre-merge audit
    |-- colab-l4-boot.md      # Remote llama-server boot & health verification
    `-- notion-digest.md      # <=15-block ADR/milestone digest template
```

## Execution Flow

1. **Plan:** In the Orca **Plan tab**, `agy` (Opus 5.5, medium effort) writes `PLAN.md` with target files, interfaces, edge cases, and test cases.
2. **Build:** In Orca **Build tabs** (parallel worktrees), `opencode` executes against `llama-server` (`127.0.0.1:11435`) with `--parallel 2` concurrent slots.
3. **Critic:** In the Orca **Contrarian tab**, `opencode -m opencode/deepseek-v4.1-flash-free` reviews a sanitized `git diff main...HEAD` (or `127.0.0.1:11436` for private reviews).
4. **Merge Gate:** In the Orca **Gate tab**, `agy` switched via `/model` to Gemini 4 Carbon runs a one-shot security, `PLAN.md` conformance, and regression audit before merging.

## Port Map

| Address | Service | Purpose |
| --- | --- | --- |
| `127.0.0.1:11435` | `llama-server` (exec) | Primary SSH-tunneled `Qwen4-35B-A3B` (`--parallel 2` slots) |
| `127.0.0.1:11436` | `llama-server` (critic) | Optional second SSH-tunneled instance (`--critic`) |

## Prerequisites

- **Linux or WSL2** (run the tunnel CLI inside WSL2/Linux to avoid native Windows OpenSSH/termios issues).
- Terminal: Ghostty + `tmux`.
- Tools: `tmux`, `opencode` (v2.x), `agy`, `hermes`, `orca`, `curl`, `ssh`, `python3`.

## Quickstart

```bash
git clone <your-repo-url> agent-harness
cd agent-harness
./bootstrap.sh
```

1. Edit `.env` and set `GEMINI_API_KEY=` for Hermes no-GPU cron (keep `.env` untracked).
2. Start the background daemon layout:
   ```bash
   ./tmux-harness.sh
   ```
3. Press `Enter` in tmux Pane 0 when ready to start the remote `llama-server` tunnel.
4. Open Orca and run all Plan, Build, Contrarian, and Gate tabs inside Orca.

`bootstrap.sh` marks scripts executable, symlinks `opencode.json`, `SOUL.md`, and `skills/` into `$HOME`, creates `.env` from `.env.example` if missing, ensures an `ed25519` SSH key exists, and prints a dependency checklist. Use `./bootstrap.sh --dry-run` to preview without modifying `$HOME`.

## Daily Workflow (Inside Orca)

1. **Plan tab (`agy`):** Run `agy` (Opus 5.5, medium effort) to write `PLAN.md`.
2. **Build tabs (`opencode` + Orca worktrees):** Run parallel Orca worktree tabs with `opencode` (`colab/exec` default). One `llama-server` instance serves `COLAB_PARALLEL=2` concurrent slots (`65536 / 2 = 32768` context per slot); additional concurrent worktrees queue cleanly. See [skills/colab-l4-boot.md](skills/colab-l4-boot.md).
3. **Contrarian tab (`opencode`):** Run `opencode -m opencode/deepseek-v4.1-flash-free` on a sanitized `git diff main...HEAD` (or batched 1-hour Freebuff overflow). For private reviews, start `./scripts/colab-job.sh --critic` (`127.0.0.1:11436`) and use `-m colab/critic`. See [skills/red-team-review.md](skills/red-team-review.md).
4. **Final Gate tab (`agy`):** Switch `agy` via `/model` to Gemini 4 Carbon and run the one-shot security, `PLAN.md` conformance, and regression audit before merging Orca worktrees. See [skills/carbon-gate.md](skills/carbon-gate.md).
5. **Ops & Memory (Hermes background):** Hermes runs in tmux Pane 1 for SQLite session search, `skills/*.md` updates, no-GPU Gemini cron (`gemini-4-hydrogen` / `gemini-3.8-flash` via `GEMINI_API_KEY`), and `<=15`-block Notion MCP digests ([skills/notion-digest.md](skills/notion-digest.md)).

## Scheduled Cron Examples

`scripts/colab-job.sh` accepts a command as positional arguments, boots the remote `llama-server` tunnel on `127.0.0.1:11435`, runs the job, and tears down on exit:

```cron
# Nightly 02:00 batch refactor/test run on remote llama-server with automatic teardown
0 2 * * * cd $HOME/agent-harness && ./scripts/colab-job.sh opencode run -m colab/exec "Run nightly test and lint sweep" >> $HOME/.harness/cron.log 2>&1
```

For no-GPU scheduled tasks (summaries, digest generation, triage), run Hermes cron directly using `GEMINI_API_KEY` from `.env`.

## Secret Isolation

- `.gitignore` and `.freebuffignore` exclude `.env`, `.env.*` (`.gitignore` keeps `!.env.example`), `*.pem`, `*.key`, `*.log`, `secrets/`, `credentials/`, and `.harness-state/`.
- `SOUL.md` forbids reading, printing, or sending `.env` or `GEMINI_API_KEY`; only sanitized `git diff main...HEAD` output is permitted in free/ad-supported critic sessions.

## Troubleshooting

- **SSH tunnel fails:** Verify `~/.ssh/id_ed25519` exists (`./bootstrap.sh`).
- **Port 11435 or 11436 already in use:** Stop any stale SSH tunnel or previous `colab-job.sh` process before re-running.
- **`opencode` cannot reach `llama-server`:** Verify the tunnel is up with `curl -fsS http://127.0.0.1:11435/v1/models`.
