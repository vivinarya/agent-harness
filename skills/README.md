# Skills Library

Central catalog of first-party workflow skills and external git submodules for `agent-harness`. All skills enforce `SOUL.md` secret-isolation rules.

## 6-Agent + Hermes Mapping

| Agent / Role | Runtime / Model | Skill Files |
| --- | --- | --- |
| `0. Searcher` | OpenCode v2 (`opencode/deepseek-v4.1-flash-free`) | [web-searcher.md](web-searcher.md) + `external/last30days` |
| `1. Planner` | `agy` (Claude Opus 5.5, medium effort) | `external/superpowers` + `external/mattpocock` |
| `2a. Builder` | OpenCode v2 (`colab/exec` on `:11435`) | `external/superpowers` + `external/mattpocock` + [colab-l4-boot.md](colab-l4-boot.md) |
| `2b. Designer` | `agy` (Claude Sonnet 5.5; `/model` -> Gemini 4 Carbon) | [frontend-design.md](frontend-design.md) + `external/mengto-design` |
| `3. Critic` | OpenCode v2 (`deepseek-v4.1-flash-free` / Freebuff / `:11436`) | [red-team-review.md](red-team-review.md) |
| `4. Merge Gate` | `agy` (`/model` -> Gemini 4 Carbon) | [carbon-gate.md](carbon-gate.md) |
| `Hermes Ops` | `hermes` (`gemini-3.5-flash-lite`) | [notion-digest.md](notion-digest.md) + self-updating `skills/*.md` |

## External Submodules (`skills/external/`)

- `skills/external/superpowers/` -> `https://github.com/obra/superpowers` (TDD, systematic debugging, verify-first execution)
- `skills/external/mattpocock/` -> `https://github.com/mattpocock/skills` (`grill-me`, spec/ADR interviewing, `handoff`)
- `skills/external/mengto-design/` -> `https://github.com/MengTo/Skills` (UI/UX systems, anti-AI-slop, motion, Three.js/WebGL)
- `skills/external/last30days/` -> `https://github.com/mvanhorn/last30days-skill` (30-day real-time HN/Reddit/GitHub/web search)

Initialize or update submodules:

```bash
git submodule update --init --recursive --depth 1
```

## Hermes Self-Updating Skills Rules

`bootstrap.sh` symlinks `~/.hermes/skills` -> `skills/`. When Hermes updates a skill file:
- Keep edits pure ASCII, concise, and technical (no decorative emojis).
- Never write `.env` values, API keys, tokens, or internal credentials into any skill file.
- Never modify `skills/external/` submodules directly; keep harness customizations in top-level `skills/*.md`.
