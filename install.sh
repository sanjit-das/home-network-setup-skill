#!/usr/bin/env bash
set -euo pipefail

SKILL_NAME="home-network-setup"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_SRC="${SCRIPT_DIR}/skills/${SKILL_NAME}"

AGENT=""
SCOPE="project"
MODE="symlink"
TARGET_DIR=""

usage() {
  cat <<'EOF'
Usage: ./install.sh --agent <agent> [--scope project|global] [--copy] [--dir <path>]

Agents:
  antigravity   Install into .agents/skills/ (or ~/.agents/skills/)
  claude        Install into .claude/skills/ (or ~/.claude/skills/)
  codex         Install into .agents/skills/ (or ~/.agents/skills/)
  cursor        Install into .cursor/skills/ (or ~/.cursor/skills/)
  copilot       Install into .github/skills/ (or ~/.copilot/skills/)
  gemini        Install into .agents/skills/ (or ~/.gemini/skills/)
  all           Install into all unique agent skill directories

Options:
  --scope project|global   Install into current repo (default) or user home
  --copy                   Copy files instead of creating symlinks
  --dir <path>             Base directory for project-scope installs (default: pwd)
  -h, --help               Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --agent)
      AGENT="${2:-}"
      shift 2
      ;;
    --scope)
      SCOPE="${2:-}"
      shift 2
      ;;
    --copy)
      MODE="copy"
      shift
      ;;
    --dir)
      TARGET_DIR="${2:-}"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [[ -z "$AGENT" ]]; then
  echo "Error: --agent is required." >&2
  usage >&2
  exit 1
fi

if [[ "$SCOPE" != "project" && "$SCOPE" != "global" ]]; then
  echo "Error: --scope must be 'project' or 'global'." >&2
  exit 1
fi

if [[ ! -d "$SKILL_SRC" ]]; then
  echo "Error: skill source directory not found: $SKILL_SRC" >&2
  exit 1
fi

BASE_DIR="${TARGET_DIR:-$(pwd)}"

dest_for() {
  local a="$1"
  if [[ "$SCOPE" == "project" ]]; then
    case "$a" in
      antigravity|codex|gemini) echo "${BASE_DIR}/.agents/skills/${SKILL_NAME}" ;;
      claude)                   echo "${BASE_DIR}/.claude/skills/${SKILL_NAME}" ;;
      cursor)                   echo "${BASE_DIR}/.cursor/skills/${SKILL_NAME}" ;;
      copilot)                  echo "${BASE_DIR}/.github/skills/${SKILL_NAME}" ;;
      *) echo "Unsupported agent: $a" >&2; exit 1 ;;
    esac
  else
    case "$a" in
      antigravity|codex) echo "${HOME}/.agents/skills/${SKILL_NAME}" ;;
      claude)            echo "${HOME}/.claude/skills/${SKILL_NAME}" ;;
      cursor)            echo "${HOME}/.cursor/skills/${SKILL_NAME}" ;;
      copilot)           echo "${HOME}/.copilot/skills/${SKILL_NAME}" ;;
      gemini)            echo "${HOME}/.gemini/skills/${SKILL_NAME}" ;;
      *) echo "Unsupported agent: $a" >&2; exit 1 ;;
    esac
  fi
}

install_to() {
  local dest="$1"
  mkdir -p "$(dirname "$dest")"
  if [[ -L "$dest" || -e "$dest" ]]; then
    rm -rf "$dest"
  fi
  if [[ "$MODE" == "symlink" ]]; then
    ln -s "$SKILL_SRC" "$dest"
    echo "Linked: $dest -> $SKILL_SRC"
  else
    cp -R "$SKILL_SRC" "$dest"
    echo "Copied: $SKILL_SRC -> $dest"
  fi
}

if [[ "$AGENT" == "all" ]]; then
  seen=""
  for a in antigravity claude codex cursor copilot gemini; do
    d="$(dest_for "$a")"
    if [[ "$seen" != *"|${d}|"* ]]; then
      install_to "$d"
      seen="${seen}|${d}|"
    fi
  done
else
  install_to "$(dest_for "$AGENT")"
fi

echo "Done."
