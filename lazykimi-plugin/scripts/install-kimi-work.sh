#!/usr/bin/env bash
set -euo pipefail

# install-kimi-work.sh — Install LazyKimi skills into Kimi Work (secondary host).
#
# This helper is the skills-only fallback. Kimi Work supports full plugins;
# this package's full-plugin loading remains experimental pending live proof.
#
# This script copies lazy-* skill directories from lazykimi-plugin/.kimi-code/skills/
# into the detected Kimi Work skills directory. It is idempotent: existing
# skills with identical SKILL.md content are skipped.

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS_SRC="${PROJECT_ROOT}/.kimi-code/skills"

# --help
if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
  cat <<EOF
Usage: bash install-kimi-work.sh [--help]

Copies LazyKimi skills (lazy-* directories) from
  ${SKILLS_SRC}
into the detected Kimi Work skills directory.

This helper imports only skills. Kimi Work supports full plugins; LazyKimi's
full-plugin route remains experimental pending live proof. Configure any local
MCP connectors you need through Kimi Work's MCP UI
(see docs/11-kimi-work-setup.md for project-bound commands).

Idempotent: skills with identical SKILL.md content are skipped.

Limitations:
  - This fallback does not install agents, commands, hooks, or sessionStart.skill.
  - MCP servers require explicit project binding and manual configuration.

Restart Kimi Work after running this script to activate imported skills.
EOF
  exit 0
fi

# Detect Kimi Work skills directory (best-effort, macOS-first)
CANDIDATES=(
  "${HOME}/.kimi-work/skills"
  "${HOME}/.kimiwork/skills"
  "${HOME}/Library/Application Support/Kimi Work/skills"
  "${HOME}/Library/Application Support/kimi-work/skills"
)

KIMI_WORK_SKILLS_DIR=""
for cand in "${CANDIDATES[@]}"; do
  if [[ -d "$(dirname "${cand}")" ]]; then
    KIMI_WORK_SKILLS_DIR="${cand}"
    break
  fi
done

if [[ -z "${KIMI_WORK_SKILLS_DIR}" ]]; then
  # Default to first candidate; user can create the dir
  KIMI_WORK_SKILLS_DIR="${HOME}/.kimi-work/skills"
  echo "WARN: No existing Kimi Work directory detected." >&2
  echo "WARN: Defaulting to ${KIMI_WORK_SKILLS_DIR}" >&2
  echo "WARN: Create the directory first if it does not exist:" >&2
  echo "WARN:   mkdir -p ${KIMI_WORK_SKILLS_DIR}" >&2
fi

echo "Kimi Work skills directory: ${KIMI_WORK_SKILLS_DIR}"
echo "Source skills directory:    ${SKILLS_SRC}"
echo ""

if [[ ! -d "${SKILLS_SRC}" ]]; then
  echo "ERROR: Source skills directory not found: ${SKILLS_SRC}" >&2
  exit 1
fi

mkdir -p "${KIMI_WORK_SKILLS_DIR}"

# Copy each lazy-* skill directory
copied=0
skipped=0
for skill_dir in "${SKILLS_SRC}"/lazy-*/; do
  [[ -d "${skill_dir}" ]] || continue
  skill_name=$(basename "${skill_dir}")
  target_dir="${KIMI_WORK_SKILLS_DIR}/${skill_name}"
  src_skill_md="${skill_dir}SKILL.md"
  tgt_skill_md="${target_dir}/SKILL.md"

  if [[ -f "${tgt_skill_md}" && -f "${src_skill_md}" ]]; then
    if diff -q "${src_skill_md}" "${tgt_skill_md}" >/dev/null 2>&1; then
      echo "SKIP  ${skill_name} (SKILL.md unchanged)"
      skipped=$((skipped + 1))
      continue
    fi
  fi

  mkdir -p "${target_dir}"
  cp -R "${skill_dir}/." "${target_dir}/"
  echo "COPY  ${skill_name}"
  copied=$((copied + 1))
done

echo ""
echo "Done: ${copied} copied, ${skipped} skipped."
echo ""
echo "Configure a project-bound local MCP connector in Kimi Work."
echo "For dashboard access, set the command to node with these arguments:"
printf '  "%s" status-dashboard --project "<absolute-project>" --dashboard-only\n' \
  "${PROJECT_ROOT}/scripts/kimi-project-mcp.js"
echo "For additional capabilities, configure only the servers you need:"
echo ""
for server in run-ledger verification status-dashboard context-graph code-intel docs; do
  printf '  lazykimi-%s: node "%s" %s --project "<absolute-project>" --mode orchestrated\n' \
    "${server}" "${PROJECT_ROOT}/scripts/kimi-project-mcp.js" "${server}"
done
echo ""
echo "Limitations:"
echo "  - This fallback imports Skills only. Use Kimi Work Personal Plugins for full plugins."
echo ""
echo "Restart Kimi Work to activate imported skills."
