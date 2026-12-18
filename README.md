# agent-harness

![Ubuntu WSL2](https://img.shields.io/badge/Host-Ubuntu%20WSL2-E95420)
![Orca](https://img.shields.io/badge/Orchestration-Orca-000000)
![OpenCode](https://img.shields.io/badge/Execution-OpenCode%20v2-3776AB)
![Colab Pro L4](https://img.shields.io/badge/GPU-Colab%20Pro%20L4-F9AB00)
![Hermes](https://img.shields.io/badge/Ops-Hermes%20%2B%20Gemini%203.5%20Flash--Lite-4285F4)

Production multi-agent coding harness running on Ubuntu (WSL2) with Ghostty + tmux in the background and 100% of interactive work inside Orca. Zero local models; remote GPU inference runs exclusively on ephemeral Google Colab Pro L4 (`llama-server`, `120 CU/month` target) alongside free/credit-backed cloud models.

## Table of Contents

- [Key Features](#key-features)
- [Architecture Overview](#architecture-overview)
- [6-Agent Orca Roster](#6-agent-orca-roster)
- [Port Map & Monthly Budget](#port-map--monthly-budget)
- [Prerequisites](#prerequisites)
- [Quickstart](#quickstart)
- [End-to-End Orca Workflow](#end-to-end-orca-workflow)
- [Scheduled Cron Examples](#scheduled-cron-examples)
- [Secret Isolation](#secret-isolation)
- [Troubleshooting](#troubleshooting)

## Key Features

- **100% Inside Orca (6-Agent Roster):** Searcher, Planner, Builder, Designer, Critic, and Merge Gate all run inside Orca tabs without opening the standalone Antigravity app.
- **Zero Local Models, Colab-Only GPU:** Remote `llama-server` (`Qwen4-35B-A3B`) on Google Colab Pro L4 over SSH port forwarding (`127.0.0.1:11435`) with `--ctx-size 65536 --parallel 2` (`32768` context per slot).
- **GCP Credit-Backed Hermes Ops:** Background `hermes` daemon defaults to `gemini-3.5-flash-lite` via `GEMINI_API_KEY` (~INR 100-400/month under a INR 1,000/month credit cap) for cron schedules, self-updating `skills/*.md`, `<=15`-block Notion MCP digests, and Telegram notifications.
- **Submodule Skill Packs:** `superpowers`, `mattpocock`, `mengto-design`, and `last30days` pinned under `skills/external/` and symlinked into OpenCode, Harness, and Hermes.
- **Strict Secret Isolation:** `.gitignore`, `.freebuffignore`, `SOUL.md`, and subagent read-denial rules ensure `.env*`, keys, logs, and credentials are never committed, printed, or sent to free/external tiers.

## Architecture Overview

```mermaid
flowchart TD
    subgraph L1["1. Context & Guardrails"]
        SOUL["SOUL.md<br/>Secret isolation & roster rules"]
        SKILLS["skills/*.md + skills/external/*<br/>superpowers, mattpocock, mengto, last30days"]
        NOTION["Notion MCP + Telegram<br/><=15-block ADRs & alerts"]
    end

    subgraph L2["2. Orca Orchestration (100% Interactive)"]
        S0["0. Searcher<br/>OpenCode (deepseek-v4.1-flash-free)"]
        S1["1. Planner<br/>agy (Opus 5.5) -> PLAN.md"]
        S2A["2a. Builder<br/>OpenCode (colab/exec) worktrees"]
        S2B["2b. Designer<br/>agy (Sonnet 5.5 / Carbon)"]
        S3["3. Critic<br/>OpenCode (DeepSeek Free / Freebuff / :11436)"]
        S4["4. Merge Gate<br/>agy (Gemini 4 Carbon)"]
    end

    subgraph L3["3. Background Daemon (Ghostty + tmux)"]
        TUNNEL["Colab SSH Tunnel<br/>127.0.0.1:11435 / :11436"]
        HERMES["Hermes Daemon<br/>gemini-3.5-flash-lite + Cron + SQLite"]
    end

    subgraph L4["4. Remote Inference (Zero Local Models)"]
        L4A["Colab Pro L4 #1 (exec)<br/>llama-server Qwen4-35B-A3B (--parallel 2)"]
        L4B["Colab Pro L4 #2 (critic, optional)<br/>llama-server Qwen4-35B-A3B"]
        CLOUD["Cloud Tiers<br/>Opus 5.5 / Sonnet 5.5 / Carbon / DeepSeek Free / Flash-Lite"]
    end

    L1 --> L2
    S2A --> TUNNEL
    S3 --> TUNNEL
    TUNNEL --> L4A
    TUNNEL --> L4B
    S0 --> CLOUD
    S1 --> CLOUD
    S2B --> CLOUD
    S4 --> CLOUD
    HERMES --> CLOUD
    HERMES --> NOTION
```

```text
agent-harness/
|-- .env.example
|-- .gitignore
|-- .freebuffignore
|-- README.md
|-- SOUL.md
|-- bootstrap.sh
|-- opencode.json
|-- tmux-harness.sh
|-- scripts/
|   |-- colab_boot.py
|   `-- colab-job.sh
`-- skills/
    |-- README.md
    |-- web-searcher.md
    |-- frontend-design.md
    |-- red-team-review.md
    |-- carbon-gate.md
    |-- colab-l4-boot.md
    |-- notion-digest.md
    `-- external/
        |-- superpowers/       (git submodule -> https://github.com/obra/superpowers)
        |-- mattpocock/        (git submodule -> https://github.com/mattpocock/skills)
        |-- mengto-design/     (git submodule -> https://github.com/MengTo/Skills)
        `-- last30days/        (git submodule -> https://github.com/mvanhorn/last30days-skill)
```

## 6-Agent Orca Roster

| # | Role | Tool & Model | Primary Skills |
| --- | --- | --- | --- |
| `0` | Searcher | OpenCode v2 (`opencode/deepseek-v4.1-flash-free`) | [skills/web-searcher.md](skills/web-searcher.md) + `skills/external/last30days` |
| `1` | Planner | `agy` (Claude Opus 5.5, medium effort) | `skills/external/superpowers` + `skills/external/mattpocock` |
| `2a` | Builder | OpenCode v2 (`colab/exec` on `:11435`, parallel worktrees) | `skills/external/superpowers` + `skills/external/mattpocock` |
| `2b` | Designer | `agy` (Claude Sonnet 5.5; `/model` -> Gemini 4 Carbon audit) | [skills/frontend-design.md](skills/frontend-design.md) + `skills/external/mengto-design` |
| `3` | Critic | OpenCode v2 (`opencode/deepseek-v4.1-flash-free`, Freebuff 1h, or `:11436`) | [skills/red-team-review.md](skills/red-team-review.md) |
| `4` | Merge Gate | `agy` (`/model` -> Gemini 4 Carbon) | [skills/carbon-gate.md](skills/carbon-gate.md) |

Background Ops: **Hermes** (`gemini-3.5-flash-lite` via `GEMINI_API_KEY`) handles cron schedules, self-updating `skills/*.md`, Notion MCP digests (`<=15` blocks), and Telegram alerts.

## Port Map & Monthly Budget

| Address | Service | Purpose |
| --- | --- | --- |
| `127.0.0.1:11435` | Colab L4 `llama-server` (`colab/exec`) | Primary SSH-tunneled `Qwen4-35B-A3B` (`--ctx-size 65536 --parallel 2`) |
| `127.0.0.1:11436` | Colab L4 `llama-server` (`colab/critic`) | Optional second SSH-tunneled session (`./scripts/colab-job.sh --critic`) |

- **Colab Pro GPU Budget:** Target `<= 120 CU/month` by keeping `KEEP_ALIVE=0` on all interactive and cron jobs so VMs tear down immediately on exit.
- **GCP Credit Budget:** Hermes runs on `gemini-3.5-flash-lite` (~INR 100-400/month under a INR 1,000/month credit cap).

## Prerequisites

- **Ubuntu (WSL2)** inside **Ghostty + tmux** (`google-colab-cli` runs inside WSL2/Linux to avoid native Windows OpenSSH/termios issues).
- Tools: `git`, `tmux`, `colab` (`google-colab-cli`), `opencode` (v2.x), `agy`, `hermes`, `orca`, `curl`, `ssh`, `python3`.

## Quickstart

```bash
git clone --recurse-submodules <your-repo-url> agent-harness
cd agent-harness
./bootstrap.sh
```

1. Edit `.env` and set `GEMINI_API_KEY=`, `NOTION_API_KEY=`, `TELEGRAM_BOT_TOKEN=`, and `TELEGRAM_CHAT_ID=` (keep `.env` untracked).
2. Start the 2-pane background daemon:
   ```bash
   ./tmux-harness.sh
   ```
3. Press `Enter` in tmux Pane 0 when ready to boot Colab L4 (`KEEP_ALIVE=0 ./scripts/colab-job.sh`). Pane 1 runs `hermes` with `HERMES_MODEL=gemini-3.5-flash-lite`.
4. Open Orca and run all 6 agents as tabs inside Orca.

`bootstrap.sh` initializes submodules, marks scripts executable, symlinks `opencode.json`, `SOUL.md`, and `skills/` into `$HOME` (`~/.config/opencode`, `~/.harness`, `~/.hermes`), creates `.env` from `.env.example` if missing, ensures an `ed25519` SSH key exists, and runs a dependency checklist. Preview without changes using `./bootstrap.sh --dry-run`.

## End-to-End Orca Workflow

1. **0. Searcher (on-demand):** Run `/search30 <topic>` in OpenCode for sanitized 30-day HN/Reddit/GitHub/web intelligence ([skills/web-searcher.md](skills/web-searcher.md)).
2. **1. Planner (`agy` Opus 5.5):** Interview requirements (`grill-me`), align on edge cases, and write `PLAN.md`.
3. **2a. Builder (`opencode` `colab/exec`):** Execute tasks in parallel Orca worktrees sharing the 2 Colab L4 slots (`65536 / 2 = 32768` context per slot) with `superpowers` TDD loops ([skills/colab-l4-boot.md](skills/colab-l4-boot.md)).
4. **2b. Designer (`agy` Sonnet 5.5 -> Carbon):** Build UI/UX with `skills/external/mengto-design` (`no-ai-design-slop`) and switch `/model` to Gemini 4 Carbon for visual audits ([skills/frontend-design.md](skills/frontend-design.md)).
5. **3. Critic (`opencode`):** Run adversarial review on sanitized `git diff main...HEAD` via `opencode/deepseek-v4.1-flash-free`, Freebuff 1h batch overflow, or private `./scripts/colab-job.sh --critic` on `:11436` ([skills/red-team-review.md](skills/red-team-review.md)).
6. **4. Merge Gate (`agy` Carbon):** Switch `/model` to Gemini 4 Carbon for final security, `PLAN.md` conformance, and regression verification ([skills/carbon-gate.md](skills/carbon-gate.md)).
7. **Hermes Ops (background):** Sync `<=15`-block Notion digests, update `skills/*.md`, and send Telegram completion alerts ([skills/notion-digest.md](skills/notion-digest.md)).

## Scheduled Cron Examples

Run an automated Colab L4 job with automatic VM teardown (`KEEP_ALIVE=0`):

```cron
# Nightly 02:00 batch test and lint sweep on Colab L4
0 2 * * * cd $HOME/agent-harness && ./scripts/colab-job.sh opencode run -m colab/exec "Run nightly test and lint sweep" >> $HOME/.harness/cron.log 2>&1
```

For no-GPU scheduled tasks (Notion digests, triage, Telegram summaries), run Hermes cron using `HERMES_MODEL=gemini-3.5-flash-lite` and `GEMINI_API_KEY` from `.env`.

## Secret Isolation

- `.gitignore` and `.freebuffignore` exclude `.env`, `.env.*` (`.gitignore` keeps `!.env.example`), `*.pem`, `*.key`, `*.log`, `secrets/`, `credentials/`, and `.harness-state/`.
- `SOUL.md` and `opencode.json` subagent permissions block reading or transmitting secret files and limit external critic runs to sanitized `git diff main...HEAD` output.

## Troubleshooting

- **Submodules empty after clone:** Run `git submodule update --init --recursive --depth 1` (or `./bootstrap.sh`).
- **SSH tunnel fails:** Verify `~/.ssh/id_ed25519` exists (`./bootstrap.sh`) and `colab sessions` lists `harness-l4`.
- **Port 11435 or 11436 already in use:** Stop any stale SSH tunnel or previous `colab-job.sh` process before re-running.
- **`opencode` cannot reach `colab/exec`:** Check `curl -fsS http://127.0.0.1:11435/v1/models`.
