#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="240"
SKILL_SLUG="aut-email-inbox-triage-filters"
REPO_URL="https://github.com/vbc-official/aut-email-inbox-triage-filters.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Mail Provider & Access Method" "Gmail filters / Gmail API, Fastmail/Dovecot Sieve, Microsoft Graph, or standard IMAP."
  printf '  - %s: %s\n' "Triage Categories & Priority Rules" "Buckets (e.g., `ActionRequired`, `Receipts`, `Newsletters`, `CI-Alerts`) and VIP/security allowlist senders."
  printf '  - %s: %s\n' "Digest Cadence & Destination" "Daily/weekly schedule and delivery target (email summary, Slack DM, or Markdown note)."
  printf '  - %s: %s\n' "Privacy & Retention Constraints" "Whether email bodies may be processed locally only or summarized via an approved endpoint."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Header-first filter rules (Sieve, Gmail XML, or API script) with protected VIP/security allowlist."
  printf '%s\n' "2. [ ] Non-destructive labeling/archiving only (no automated permanent deletion)."
  printf '%s\n' "3. [ ] Read-only `--dry-run` verification log before enabling live mailbox mutations."
  printf '%s\n' "4. [ ] Daily digest template or summary output verified against sample threads."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
