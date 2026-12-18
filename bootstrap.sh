#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DRY_RUN=0

usage() {
  cat <<'EOF'
Usage: ./bootstrap.sh [--dry-run] [-h|--help]

Options:
  --dry-run   Preview all actions without modifying the repository or $HOME.
  -h, --help  Show this help message.
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --dry-run)
      DRY_RUN=1
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'ERROR: unknown argument: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

run() {
  if [ "$DRY_RUN" = "1" ]; then
    printf '[dry-run] %s\n' "$*"
  else
    "$@"
  fi
}

# 1. Mark scripts executable
run chmod +x "$ROOT/bootstrap.sh" "$ROOT/tmux-harness.sh" "$ROOT/scripts/colab-job.sh"

# 2. Initialize or update external skill submodules
if [ -f "$ROOT/.gitmodules" ]; then
  run git -C "$ROOT" submodule update --init --recursive --depth 1
fi

# 3. Create config directories
OPENCODE_DIR="${HOME}/.config/opencode"
HARNESS_DIR="${HOME}/.harness"
HERMES_DIR="${HOME}/.hermes"
run mkdir -p "$OPENCODE_DIR" "$HARNESS_DIR" "$HERMES_DIR"

# 4. Symlink opencode.json, SOUL.md, and skills/ (including Hermes self-updating skills)
OPENCODE_LINK="${OPENCODE_DIR}/opencode.json"
if [ -e "$OPENCODE_LINK" ] && [ ! -L "$OPENCODE_LINK" ]; then
  BACKUP="${OPENCODE_LINK}.bak.$(date +%s)"
  run mv "$OPENCODE_LINK" "$BACKUP"
fi
run ln -sfn "$ROOT/opencode.json" "$OPENCODE_LINK"
run ln -sfn "$ROOT/skills" "${OPENCODE_DIR}/skills"
run ln -sfn "$ROOT/SOUL.md" "${HARNESS_DIR}/SOUL.md"
run ln -sfn "$ROOT/skills" "${HARNESS_DIR}/skills"
run ln -sfn "$ROOT/skills" "${HERMES_DIR}/skills"

# 5. Initialize .env from .env.example if missing
if [ ! -f "$ROOT/.env" ]; then
  run cp "$ROOT/.env.example" "$ROOT/.env"
  run chmod 600 "$ROOT/.env"
fi

# 6. Ensure ed25519 or ecdsa SSH key exists for google-colab-cli
SSH_DIR="${HOME}/.ssh"
if [ ! -f "${SSH_DIR}/id_ed25519" ] && [ ! -f "${SSH_DIR}/id_ecdsa" ]; then
  run mkdir -p "$SSH_DIR"
  run chmod 700 "$SSH_DIR"
  run ssh-keygen -t ed25519 -N "" -f "${SSH_DIR}/id_ed25519" -C "agent-harness"
fi

# 7. Dependency checklist
printf '\nDependency checklist:\n'
missing=0
for tool in git tmux colab opencode agy hermes orca curl ssh python3; do
  if command -v "$tool" >/dev/null 2>&1; then
    if [ "$tool" = "opencode" ]; then
      ver="$(opencode --version 2>/dev/null || true)"
      major="$(printf '%s' "$ver" | grep -oE '[0-9]+' | head -n 1 || true)"
      if [ "$major" != "2" ]; then
        printf '  [warn] opencode (found version %s; expected 2.x)\n' "${ver:-unknown}"
      else
        printf '  [ok]   opencode (%s)\n' "$ver"
      fi
    else
      printf '  [ok]   %s\n' "$tool"
    fi
  else
    printf '  [missing] %s\n' "$tool"
    missing=$((missing + 1))
  fi
done

if [ -f "$ROOT/.env" ]; then
  if ! grep -qE '^GEMINI_API_KEY=.+' "$ROOT/.env"; then
    printf '  [warn] GEMINI_API_KEY empty in .env (Hermes gemini-3.5-flash-lite cron disabled)\n'
  fi
fi

printf '\nMissing tools: %d\n' "$missing"
exit 0
