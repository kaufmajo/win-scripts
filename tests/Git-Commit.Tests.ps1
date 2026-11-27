$ErrorActionPreference = 'Stop'
$scriptPath = Join-Path $PSScriptRoot '..\Git-Commit.ps1'
$root = Join-Path ([IO.Path]::GetTempPath()) "git-commit-test-$([guid]::NewGuid().ToString('N'))"
$originalLocation = Get-Location
$originalGlobalConfig = $env:GIT_CONFIG_GLOBAL
$originalNoSystem = $env:GIT_CONFIG_NOSYSTEM
$answers = [Collections.Generic.Queue[object]]::new()

function Read-Host {
    param ([string]$Prompt)
    if ($answers.Count -eq 0) { throw "Unexpected prompt: $Prompt" }
    $expected = $answers.Dequeue()
    if ($Prompt -notlike $expected.Prompt) { throw "Unexpected prompt: $Prompt" }
    $expected.Answer
}

function copilot {
    begin { $inputLines = @() }
    process { $inputLines += $_ }
    end {
        if (($inputLines -join "`n") -notmatch 'diff --git') {
            throw 'Copilot did not receive a diff.'
        }
        $global:LASTEXITCODE = 0
        'Test commit message'
    }
}

function Assert-True {
    param ([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw "Assertion failed: $Message" }
}

try {
    New-Item -ItemType Directory -Path $root | Out-Null
    $env:GIT_CONFIG_GLOBAL = Join-Path $root 'global-config'
    $env:GIT_CONFIG_NOSYSTEM = '1'
    $repo = Join-Path $root 'repo'
    git init --quiet $repo
    if ($LASTEXITCODE -ne 0) { throw 'Could not initialize test repository.' }
    Set-Location $repo
    git config user.name 'Test User'
    git config user.email 'test@example.invalid'
    Set-Content tracked.txt 'initial'
    Set-Content .gitignore 'ignored.txt'
    git add --all
    git commit --quiet -m 'Initial'
    if ($LASTEXITCODE -ne 0) { throw 'Could not create initial commit.' }

    & $scriptPath
    Assert-True ($answers.Count -eq 0) 'a clean repository requires no prompt'

    Set-Content tracked.txt 'modified'
    Set-Content new.txt 'new'
    Set-Content ignored.txt 'ignored'
    $answers.Enqueue(@{ Prompt = '*including untracked files*excluding ignored files*'; Answer = '' })
    & $scriptPath
    Assert-True ($answers.Count -eq 0) 'staging prompt was shown'
    Assert-True (@(git diff --cached --name-only).Count -eq 0) 'default answer does not stage files'

    git add tracked.txt
    $answers.Enqueue(@{ Prompt = 'Commit these staged changes*'; Answer = 'n' })
    & $scriptPath
    Assert-True ($answers.Count -eq 0) 'already-staged changes skip the staging prompt'
    Assert-True (@(git diff --cached --name-only).Count -eq 1) 'existing staging is preserved'
    git restore --staged tracked.txt

    New-Item -ItemType Directory -Path 'subdirectory' | Out-Null
    Set-Location (Join-Path $repo 'subdirectory')
    $answers.Enqueue(@{ Prompt = '*including untracked files*excluding ignored files*'; Answer = 'y' })
    $answers.Enqueue(@{ Prompt = 'Commit these staged changes*'; Answer = 'n' })
    & $scriptPath
    $staged = @(git diff --cached --name-only --no-relative)
    Assert-True ($answers.Count -eq 0) 'staging and commit prompts were shown'
    Assert-True ($staged.Count -eq 2 -and 'tracked.txt' -in $staged -and 'new.txt' -in $staged) `
        'all tracked and untracked changes are staged from a subdirectory, but ignored files are not'

    Write-Host 'Git-Commit staging tests passed.'
}
finally {
    Set-Location $originalLocation
    $env:GIT_CONFIG_GLOBAL = $originalGlobalConfig
    $env:GIT_CONFIG_NOSYSTEM = $originalNoSystem
    if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
}
