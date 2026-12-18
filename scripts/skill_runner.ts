import fs from "node:fs";
import path from "node:path";

export interface SkillInputSpec {
  field: string;
  detail: string;
}

export interface WorkflowStepSpec {
  stepTitle: string;
  actions: string[];
}

export interface SkillSpecification {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  language: string;
  inputsRequired: SkillInputSpec[];
  workflowSteps: WorkflowStepSpec[];
  rules: string[];
  pitfalls: string[];
  checklist: string[];
}

export interface ValidationSummary {
  slug: string;
  ready: boolean;
  readinessPercent: number;
  presentFields: string[];
  missingFields: string[];
}

export const SKILL_SPEC: SkillSpecification = {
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
};

export function createInputTemplate(): Record<string, string> {
  const template: Record<string, string> = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    template[item.field] = "";
  }
  return template;
}

export function validateSkillInput(payload: Record<string, unknown>): ValidationSummary {
  const presentFields: string[] = [];
  const missingFields: string[] = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const raw = payload[item.field];
    const hasValue = raw !== undefined && raw !== null && String(raw).trim().length > 0;
    if (hasValue) presentFields.push(item.field);
    else missingFields.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const readinessPercent = total > 0 ? Math.round((presentFields.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missingFields.length === 0, readinessPercent, presentFields, missingFields };
}

function runCli(): void {
  const args = process.argv.slice(2);
  if (args.includes("--checklist")) {
    console.log(SKILL_SPEC.checklist.map((item, idx) => `${idx + 1}. [ ] ${item}`).join("\n"));
    return;
  }
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const outPath = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(outPath, JSON.stringify(createInputTemplate(), null, 2) + "\n", "utf8");
    console.log("Wrote template:", outPath);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const parsed = JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")) as Record<string, unknown>;
    const result = validateSkillInput(parsed);
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    inputs: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (process.argv[1] && process.argv[1].endsWith("skill_runner.ts")) {
  runCli();
}
