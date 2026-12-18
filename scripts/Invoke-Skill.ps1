<#
.SYNOPSIS
PowerShell runner for standalone skill repository aut-email-inbox-triage-filters.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal', 'Playbook')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/aut-email-inbox-triage-filters'
)

$ErrorActionPreference = 'Stop'
$SkillId = '240'
$SkillSlug = 'aut-email-inbox-triage-filters'
$RepoUrl = 'https://github.com/vbc-official/aut-email-inbox-triage-filters.git'

$RequiredInputs = @(
    @{ Field = 'Mail Provider & Access Method'; Detail = 'Gmail filters / Gmail API, Fastmail/Dovecot Sieve, Microsoft Graph, or standard IMAP.' },
    @{ Field = 'Triage Categories & Priority Rules'; Detail = 'Buckets (e.g., `ActionRequired`, `Receipts`, `Newsletters`, `CI-Alerts`) and VIP/security allowlist senders.' },
    @{ Field = 'Digest Cadence & Destination'; Detail = 'Daily/weekly schedule and delivery target (email summary, Slack DM, or Markdown note).' },
    @{ Field = 'Privacy & Retention Constraints'; Detail = 'Whether email bodies may be processed locally only or summarized via an approved endpoint.' }
)
$Checklist = @(
    'Header-first filter rules (Sieve, Gmail XML, or API script) with protected VIP/security allowlist.',
    'Non-destructive labeling/archiving only (no automated permanent deletion).',
    'Read-only `--dry-run` verification log before enabling live mailbox mutations.',
    'Daily digest template or summary output verified against sample threads.'
)

$WorkflowSteps = @(
    @{ Step = 'Define Protected Allowlist and Categories'; Actions = @('List VIP senders, security/2FA domains, and billing addresses that must always remain in the primary Inbox.', 'Define mutually exclusive labels/folders and their matching priority order (top-down short-circuit).') },
    @{ Step = 'Author Header-Based Filter Rules'; Actions = @('Use `List-Id` / `List-Unsubscribe` headers to catch newsletters and mailing lists cleanly.', 'Target CI/bot noise using `Auto-Submitted: auto-generated` or specific `From` + `Subject` patterns in Sieve or Gmail filter XML.') },
    @{ Step = 'Build Safe Digest Collector (If Needed)'; Actions = @('Query unread messages in the `Digest-Queue` label over the last 24 hours via read-only IMAP/API.', 'Extract sender, subject, timestamp, and a short snippet into a grouped Markdown/HTML summary.') },
    @{ Step = 'Apply Labels Idempotently After Delivery'; Actions = @('Only mark queued messages as `Digested` / `Archived` after the digest summary has been successfully sent or written.', 'Support `--dry-run` to print `[WOULD ARCHIVE]` / `[WOULD LABEL]` without altering mailbox flags.') },
    @{ Step = 'Audit False Positives'; Actions = @('Review the `Triage/Filtered` folder after 48 hours to ensure no high-priority human messages were misclassified.', 'Refine header rules and document how to add new exceptions.') }
)
$Rules = @(
    'Zero-delete rule: automated triage uses `archive`, `mark-read`, or `move-to-folder`, never `EXPUNGE` or permanent delete.',
    'Sieve stop rule: always end a matched `if` block with `stop;` in Sieve scripts so later rules do not double-file the message.',
    'IMAP safety: open mailboxes in `EXAMINE` (read-only) mode during dry runs so `\Seen` flags are not accidentally mutated.',
    'Header precedence: `List-Id` > `From` domain > `Subject` keyword.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Automated Email Triage Rules, Labeling, and Digest Summaries'
            Category = 'Workflow Automation & Scripting'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Playbook' {
        Write-Output "Playbook for $SkillSlug ($SkillId)"
        for ($i = 0; $i -lt $WorkflowSteps.Count; $i++) {
            Write-Output ("{0}. {1}" -f ($i + 1), $WorkflowSteps[$i].Step)
            foreach ($act in $WorkflowSteps[$i].Actions) { Write-Output "   - $act" }
        }
        Write-Output "Rules:"
        foreach ($r in $Rules) { Write-Output "  * $r" }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
