# Automated Email Triage Rules, Labeling, and Digest Summaries (Quy tắc phân loại Email tự động, gắn nhãn và tóm tắt hộp thư hàng ngày)

> **Category / Danh mục:** Workflow Automation & Scripting | **Repository:** `vbc-official/aut-email-inbox-triage-filters` | **License:** MIT

- **EN:** Designs deterministic email triage pipelines using Sieve, Gmail filters, or IMAP/Graph API scripts to categorize messages, quarantine noise, extract action items, and generate daily digests without data loss.
- **VI:** **Quy tắc phân loại Email tự động, gắn nhãn và tóm tắt hộp thư hàng ngày** - Thiết kế luồng lọc email tất định bằng Sieve, bộ lọc Gmail hoặc script IMAP/Graph API để phân loại thư, cách ly tin rác, trích xuất đầu việc và gửi bản tóm tắt ngày an toàn.

---

## 1. Overview & Core Capabilities / Tổng quan & Chức năng

This bilingual SEO skill equips AI agents and practitioners with a complete, repeatable execution workflow for **Automated Email Triage Rules, Labeling, and Digest Summaries** (**Quy tắc phân loại Email tự động, gắn nhãn và tóm tắt hộp thư hàng ngày**):
1. **Input Schema Enforcement / Kiểm tra đầu vào:** Validates 4 required input fields before execution begins.
2. **Structured 5-Step Workflow / Quy trình 5 bước chuẩn:** Guides execution from discovery and standards checks through final deliverable generation.
3. **Guardrails & Quality Gate / Kiểm soát chất lượng:** Enforces domain rules, highlights common failure modes, and provides a 4-item verification checklist.

## 2. When to Use & Sample Prompts / Khi nào sử dụng & Câu lệnh mẫu

- Taming high-volume notification, newsletter, receipt, or support inboxes with deterministic routing rules.
- Generating a single daily digest of low-priority newsletters or automated alerts instead of constant interruptions.
- Setting up server-side Sieve or Gmail filter rules that run reliably even when your laptop is off.
- Building an IMAP/API triage script that labels or archives emails safely with dry-run auditing.

**Sample Prompts (EN / VI):**
- *"Use `aut-email-inbox-triage-filters` to execute Automated Email Triage Rules, Labeling, and Digest Summaries for my current project."*
- *"Áp dụng skill `aut-email-inbox-triage-filters` (Quy tắc phân loại Email tự động, gắn nhãn và tóm tắt hộp thư hàng ngày) cho dự án hiện tại và xuất checklist nghiệm thu."*
- *"Generate the required input template and verification checklist for Automated Email Triage Rules, Labeling, and Digest Summaries."*

## 3. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn

- Never auto-delete emails in automated triage; archive, label, or move to a review folder (`Triage/LowPriority`) so nothing is permanently lost.
- Match on reliable machine headers (`List-Id`, `Auto-Submitted`, `X-GitHub-Reason`, SPF/DKIM-verified `From`) before fragile subject-line keywords.
- Always run new programmatic triage rules in `--dry-run` (read-only) mode first and log every proposed action.
- Separate transactional/security alerts (bank, 2FA, billing) into a protected allowlist so they are never muted or digested.

## 4. Required Inputs / Dữ liệu đầu vào

| Input Field | Requirement & Format |
| :--- | :--- |
| **Mail Provider & Access Method** | Gmail filters / Gmail API, Fastmail/Dovecot Sieve, Microsoft Graph, or standard IMAP. |
| **Triage Categories & Priority Rules** | Buckets (e.g., `ActionRequired`, `Receipts`, `Newsletters`, `CI-Alerts`) and VIP/security allowlist senders. |
| **Digest Cadence & Destination** | Daily/weekly schedule and delivery target (email summary, Slack DM, or Markdown note). |
| **Privacy & Retention Constraints** | Whether email bodies may be processed locally only or summarized via an approved endpoint. |

**Sample JSON Payload (`input.json`):**
```json
{
  "Mail Provider & Access Method": "<Gmail filters / Gmail API, Fastmail/Dovecot Siev>",
  "Triage Categories & Priority Rules": "<Buckets (e.g., `ActionRequired`, `Receipts`, `Ne>",
  "Digest Cadence & Destination": "<Daily/weekly schedule and delivery target (email>",
  "Privacy & Retention Constraints": "<Whether email bodies may be processed locally on>"
}
```

## 5. Step-by-Step Workflow / Quy trình thực hiện từng bước

### Step 1: Define Protected Allowlist and Categories
  - List VIP senders, security/2FA domains, and billing addresses that must always remain in the primary Inbox.
  - Define mutually exclusive labels/folders and their matching priority order (top-down short-circuit).

### Step 2: Author Header-Based Filter Rules
  - Use `List-Id` / `List-Unsubscribe` headers to catch newsletters and mailing lists cleanly.
  - Target CI/bot noise using `Auto-Submitted: auto-generated` or specific `From` + `Subject` patterns in Sieve or Gmail filter XML.

### Step 3: Build Safe Digest Collector (If Needed)
  - Query unread messages in the `Digest-Queue` label over the last 24 hours via read-only IMAP/API.
  - Extract sender, subject, timestamp, and a short snippet into a grouped Markdown/HTML summary.

### Step 4: Apply Labels Idempotently After Delivery
  - Only mark queued messages as `Digested` / `Archived` after the digest summary has been successfully sent or written.
  - Support `--dry-run` to print `[WOULD ARCHIVE]` / `[WOULD LABEL]` without altering mailbox flags.

### Step 5: Audit False Positives
  - Review the `Triage/Filtered` folder after 48 hours to ensure no high-priority human messages were misclassified.
  - Refine header rules and document how to add new exceptions.

## 6. Rules, Formulas & Guardrails / Quy tắc & Định mức kiểm soát

- Zero-delete rule: automated triage uses `archive`, `mark-read`, or `move-to-folder`, never `EXPUNGE` or permanent delete.
- Sieve stop rule: always end a matched `if` block with `stop;` in Sieve scripts so later rules do not double-file the message.
- IMAP safety: open mailboxes in `EXAMINE` (read-only) mode during dry runs so `\Seen` flags are not accidentally mutated.
- Header precedence: `List-Id` > `From` domain > `Subject` keyword.

## 7. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu

### Common Pitfalls to Avoid
- [!] Using broad keyword rules like `invoice` or `alert` that archive real client emails or security warnings.
- [!] Opening an IMAP folder with `SELECT` and fetching `BODY[]` instead of `BODY.PEEK[]`, accidentally marking unread emails as read.
- [!] Forgetting `stop;` in Sieve rules, causing messages to be filed into multiple folders.

### Verification Checklist
- [ ] Header-first filter rules (Sieve, Gmail XML, or API script) with protected VIP/security allowlist.
- [ ] Non-destructive labeling/archiving only (no automated permanent deletion).
- [ ] Read-only `--dry-run` verification log before enabling live mailbox mutations.
- [ ] Daily digest template or summary output verified against sample threads.

## 8. Installation & Repository Layout / Hướng dẫn Cài đặt & Cấu trúc Kho

### Quick Install / Cài đặt nhanh
```bash
git clone https://github.com/vbc-official/aut-email-inbox-triage-filters.git
```

- **Antigravity Plugin:** Copy this repository into `%USERPROFILE%\.gemini\config\plugins\aut-email-inbox-triage-filters` (Windows) or `~/.gemini/config/plugins/aut-email-inbox-triage-filters` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** Copy `skills/aut-email-inbox-triage-filters/` into `.agents/skills/aut-email-inbox-triage-filters` or `.claude/skills/aut-email-inbox-triage-filters`.

### Repository Layout / Cấu trúc tệp
```text
aut-email-inbox-triage-filters/
├── SKILL.md                              # Bilingual EN/VI agent instruction specification
├── skills/aut-email-inbox-triage-filters/SKILL.md         # Plugin-compatible skill path
├── plugin.json                           # Antigravity plugin manifest
├── README.md                             # Bilingual EN/VI user & SEO guide
└── assets/icon.svg
```

## License / Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
