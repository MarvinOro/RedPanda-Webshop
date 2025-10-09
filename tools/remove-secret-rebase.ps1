# PowerShell helper script to assist with interactive rebase
# Usage: run in repo root (C:\Users\mirey\store) in PowerShell
# This script will:
# 1. Create a backup branch
# 2. Start an interactive rebase at the parent of the offending commit
# 3. Pause so you can mark the offending commit as 'edit' and save the rebase todo
# 4. After rebase stops on the commit, it will prompt you to edit files, amend, and continue
# 5. When rebase completes it will verify that the secret string no longer appears and then force-push

param(
    [string]$offendingCommit = '1ebe7c07fbc405573abbcb6a1482768b7ae338c7',
    [string]$secretPattern = '<REDACTED_STRIPE_SECRET>'
)

Write-Host "Creating backup branch 'backup-main-before-scrub'..."
# create backup branch only if it doesn't exist
if (-not (git rev-parse --verify --quiet backup-main-before-scrub)) {
    git branch backup-main-before-scrub
}

# create an offline bundle of the entire repo as a safety net
$bundlePath = Join-Path (Get-Item ..).FullName 'redpanda-backup.bundle'
Write-Host "Creating offline bundle backup at $bundlePath ..."
git bundle create $bundlePath --all

# Also bundle the backup branch specifically, then delete it locally to avoid verification finding the secret
$backupBundle = Join-Path (Get-Item ..).FullName 'backup-main-before-scrub.bundle'
if (git rev-parse --verify --quiet backup-main-before-scrub) {
    Write-Host "Bundling backup branch to $backupBundle and deleting local branch to avoid verification noise..."
    git bundle create $backupBundle refs/heads/backup-main-before-scrub
    git branch -D backup-main-before-scrub
}

Write-Host "Starting interactive rebase at parent of offending commit ($offendingCommit^)..."
Write-Host "When the editor opens, change 'pick' to 'edit' for the offending commit(s), save and exit."

# Start interactive rebase - user edits the todo list in their editor
git rebase -i ${offendingCommit}^

Write-Host "Rebase has stopped for you to edit the offending commit. Follow these steps:" -ForegroundColor Yellow
Write-Host "1) Edit the files to remove the secret (server/server.js and any other files)." -ForegroundColor Yellow
Write-Host "2) Stage the changes: git add <files>" -ForegroundColor Yellow
Write-Host "3) Amend the commit: git commit --amend --no-edit" -ForegroundColor Yellow
Write-Host "4) Continue the rebase: git rebase --continue" -ForegroundColor Yellow

Read-Host -Prompt "Press Enter after you have amended the commit and continued the rebase until it's complete"

Write-Host "Verifying the secret does not appear in recent history..."
try {
    $found = git log -S $secretPattern --source --all --pretty=oneline 2>$null
} catch {
    $found = $null
}
if ($found -and $found.Trim() -ne '') {
        Write-Host "WARNING: The secret pattern was still found in the repository history:" -ForegroundColor Red
        Write-Host $found
        Write-Host "You may need to repeat the rebase for additional commits or use git-filter-repo for a full scrub." -ForegroundColor Red
        exit 1
}

Write-Host "No matches for the secret pattern were found. Ready to force-push the cleaned branch." -ForegroundColor Green

$confirm = Read-Host -Prompt "Type 'YES' to force-push cleaned history to origin/main"
if ($confirm -eq 'YES') {
    git push --force-with-lease origin main:main
    Write-Host "Force-push completed. Remember to rotate the exposed key in Stripe if you haven't." -ForegroundColor Green
} else {
    Write-Host "Aborted push. Review local history and push manually when ready." -ForegroundColor Yellow
}
