<#
.SYNOPSIS
    Generate a commit message for staged changes using GitHub Copilot CLI.
.DESCRIPTION
    Run from the repository to commit. Staged diffs are sent to Copilot.
    If nothing is staged, the script can stage all non-ignored changes,
    including untracked files. It asks before committing and again before pushing.
#>

$ErrorActionPreference = 'Stop'

if (-not (Get-Command git -ErrorAction SilentlyContinue) -or
    -not (Get-Command copilot -ErrorAction SilentlyContinue)) {
    throw 'Git and GitHub Copilot CLI must be installed and available on PATH.'
}

$branch = git symbolic-ref --quiet --short HEAD
if ($LASTEXITCODE -ne 0) {
    throw 'A checked-out branch is required.'
}

git diff --cached --quiet --exit-code --no-ext-diff
if ($LASTEXITCODE -eq 0) {
    $changes = @(git -c status.relativePaths=false status --short --untracked-files=normal)
    if ($LASTEXITCODE -ne 0) {
        throw 'Could not inspect working tree changes.'
    }
    if ($changes.Count -eq 0) {
        Write-Host 'No changes to commit.'
        return
    }

    Write-Host "No staged changes. Changes in the repository:`n"
    $changes | ForEach-Object { Write-Host $_ }
    Write-Host ''
    if ((Read-Host 'Stage ALL changed files in the repository, including untracked files (excluding ignored files)? [y/N]') -notmatch '^(y|yes)$') {
        Write-Host 'Staging cancelled.'
        return
    }

    $currentBranch = git symbolic-ref --quiet --short HEAD
    if ($LASTEXITCODE -ne 0 -or $currentBranch -cne $branch) {
        throw 'The branch changed. Run the script again.'
    }
    git add --all -- ':/'
    if ($LASTEXITCODE -ne 0) {
        throw 'Could not stage all changes.'
    }

    git diff --cached --quiet --exit-code --no-ext-diff
    if ($LASTEXITCODE -eq 0) {
        Write-Host 'No changes were staged.'
        return
    }
}
if ($LASTEXITCODE -ne 1) {
    throw 'Could not inspect staged changes.'
}

$tree = git write-tree
if ($LASTEXITCODE -ne 0) {
    throw 'Could not record the staged snapshot.'
}
$diff = @(git diff --cached --no-ext-diff --no-textconv --no-color --no-relative)
if ($LASTEXITCODE -ne 0) {
    throw 'Could not read the staged diff.'
}

Write-Host "Branch: $branch"
git diff --cached --stat --no-ext-diff --no-textconv --no-color --no-relative
if ($LASTEXITCODE -ne 0) {
    throw 'Could not summarize staged changes.'
}
Write-Host 'Generating commit message...'

$OutputEncoding = [System.Text.UTF8Encoding]::new()
$prompt = @(
    'Write a concise Git commit message for the staged diff below. Output only the commit message, without quotes or Markdown.'
    ''
    $diff
)
$message = (($prompt | copilot --silent --available-tools=none) -join "`n").Trim()
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($message)) {
    throw 'Copilot did not generate a commit message. Check that the CLI is signed in.'
}

Write-Host "`nProposed commit message:`n$message`n"
if ((Read-Host 'Commit these staged changes? [y/N]') -notmatch '^(y|yes)$') {
    Write-Host 'Commit cancelled.'
    return
}

$currentBranch = git symbolic-ref --quiet --short HEAD
$currentTree = git write-tree
if ($LASTEXITCODE -ne 0) {
    throw 'Could not inspect the staged snapshot.'
}
$currentDiff = @(git diff --cached --no-ext-diff --no-textconv --no-color --no-relative)
if ($LASTEXITCODE -ne 0 -or $currentBranch -cne $branch -or $currentTree -cne $tree -or
    ($currentDiff -join "`n") -cne ($diff -join "`n")) {
    throw 'The branch or staged changes changed. Run the script again.'
}

git commit -m $message
if ($LASTEXITCODE -ne 0) {
    throw 'Commit failed; nothing was pushed.'
}

if ((Read-Host 'Push the current branch? [y/N]') -match '^(y|yes)$') {
    git push
    if ($LASTEXITCODE -ne 0) {
        throw 'Push failed. The commit remains local.'
    }
}