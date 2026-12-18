#!/usr/bin/env python3
"""Python runner and input validator for aut-email-inbox-triage-filters."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "240",
  "slug": "aut-email-inbox-triage-filters",
  "title": "Automated Email Triage Rules, Labeling, and Digest Summaries",
  "description": "Designs deterministic email triage pipelines using Sieve, Gmail filters, or IMAP/Graph API scripts to categorize messages, quarantine noise, extract action items, and generate daily digests without data loss.",
  "category": "Workflow Automation & Scripting",
  "language": "en",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Mail Provider & Access Method",
      "detail": "Gmail filters / Gmail API, Fastmail/Dovecot Sieve, Microsoft Graph, or standard IMAP."
    },
    {
      "field": "Triage Categories & Priority Rules",
      "detail": "Buckets (e.g., `ActionRequired`, `Receipts`, `Newsletters`, `CI-Alerts`) and VIP/security allowlist senders."
    },
    {
      "field": "Digest Cadence & Destination",
      "detail": "Daily/weekly schedule and delivery target (email summary, Slack DM, or Markdown note)."
    },
    {
      "field": "Privacy & Retention Constraints",
      "detail": "Whether email bodies may be processed locally only or summarized via an approved endpoint."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Define Protected Allowlist and Categories",
      "actions": [
        "List VIP senders, security/2FA domains, and billing addresses that must always remain in the primary Inbox.",
        "Define mutually exclusive labels/folders and their matching priority order (top-down short-circuit)."
      ]
    },
    {
      "stepTitle": "Author Header-Based Filter Rules",
      "actions": [
        "Use `List-Id` / `List-Unsubscribe` headers to catch newsletters and mailing lists cleanly.",
        "Target CI/bot noise using `Auto-Submitted: auto-generated` or specific `From` + `Subject` patterns in Sieve or Gmail filter XML."
      ]
    },
    {
      "stepTitle": "Build Safe Digest Collector (If Needed)",
      "actions": [
        "Query unread messages in the `Digest-Queue` label over the last 24 hours via read-only IMAP/API.",
        "Extract sender, subject, timestamp, and a short snippet into a grouped Markdown/HTML summary."
      ]
    },
    {
      "stepTitle": "Apply Labels Idempotently After Delivery",
      "actions": [
        "Only mark queued messages as `Digested` / `Archived` after the digest summary has been successfully sent or written.",
        "Support `--dry-run` to print `[WOULD ARCHIVE]` / `[WOULD LABEL]` without altering mailbox flags."
      ]
    },
    {
      "stepTitle": "Audit False Positives",
      "actions": [
        "Review the `Triage/Filtered` folder after 48 hours to ensure no high-priority human messages were misclassified.",
        "Refine header rules and document how to add new exceptions."
      ]
    }
  ],
  "rules": [
    "Zero-delete rule: automated triage uses `archive`, `mark-read`, or `move-to-folder`, never `EXPUNGE` or permanent delete.",
    "Sieve stop rule: always end a matched `if` block with `stop;` in Sieve scripts so later rules do not double-file the message.",
    "IMAP safety: open mailboxes in `EXAMINE` (read-only) mode during dry runs so `\\Seen` flags are not accidentally mutated.",
    "Header precedence: `List-Id` > `From` domain > `Subject` keyword."
  ],
  "pitfalls": [
    "Using broad keyword rules like `invoice` or `alert` that archive real client emails or security warnings.",
    "Opening an IMAP folder with `SELECT` and fetching `BODY[]` instead of `BODY.PEEK[]`, accidentally marking unread emails as read.",
    "Forgetting `stop;` in Sieve rules, causing messages to be filed into multiple folders."
  ],
  "checklist": [
    "Header-first filter rules (Sieve, Gmail XML, or API script) with protected VIP/security allowlist.",
    "Non-destructive labeling/archiving only (no automated permanent deletion).",
    "Read-only `--dry-run` verification log before enabling live mailbox mutations.",
    "Daily digest template or summary output verified against sample threads."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
