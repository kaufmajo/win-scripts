#---------------------------------------------------------------
# Get current base directory - Prefer PSScriptRoot when available; fall back to MyInvocation

$baseDirectory = $PSScriptRoot

#---------------------------------------------------------------
# Dot Source required Function Libraries

. $baseDirectory\library\function\Function_Write-MainHeader.ps1
. $baseDirectory\library\function\Function_Write-SectionHeader.ps1

#---------------------------------------------------------------
# Main Header

Write-MainHeader -Title "Install Script" -Subtitle "Version 2.2"

#---------------------------------------------------------------
# Dot Source required Function Libraries

. $baseDirectory\library\function\Function_Test-IsAdmin.ps1

#--------------------------------------------------------------------------
# Init

$winget = [ordered]@{
    Visual_Code                          = 'winget install --id=Microsoft.VisualStudioCode -e'
    VisualStudioCommunity                = 'winget install --id=Microsoft.VisualStudio.2022.Community  -e'
    Notepad_PlusPlus                     = 'winget install --id=Notepad++.Notepad++ -e'
    Neovim                               = 'winget install --id=Neovim.Neovim -e'
    DockerDesktop                        = 'winget install --id=Docker.DockerDesktop  -e'
    Thunderbird                          = 'winget install --id Mozilla.Thunderbird -e'
    DeltaChat                            = 'winget install --id=DeltaChat.DeltaChat -e'
    Total_Commander                      = 'winget install --id Ghisler.TotalCommander -e'
    Azure_Storage_Explorer               = 'winget install --id=Microsoft.Azure.StorageExplorer -e'
    VLC                                  = 'winget install --id=VideoLAN.VLC  -e'
    Git                                  = 'winget install --id=Git.Git -e'
    GithubCli                            = 'winget install --id GitHub.cli -e'
    AzureCli                             = 'winget install --id Microsoft.AzureCLI -e'
    # Nmap                                 = 'winget install --id=Insecure.Nmap -e'
    Python                               = 'winget install --id=Python.Python.3.13 -e'
    NodeJs                               = 'winget install --id=OpenJS.NodeJS.LTS -e'
    # Postman                              = 'winget install --id=Postman.Postman  -e'
    OhMyPosh_Styles_for_Windows_Terminal = 'winget install --id=JanDeDobbeleer.OhMyPosh -e'
    DBeaver                              = 'winget install --id DBeaver.DBeaver.Community -e'
    HeidiSQL                             = 'winget install --id=HeidiSQL.HeidiSQL -e'
    # MySQL_Workbench                      = 'winget install -e --id Oracle.MySQLWorkbench'
    Firefox                              = 'winget install --id Mozilla.Firefox -e'
    Chrome                               = 'winget install --id=Google.Chrome -e'
    Brave                                = 'winget install --id=Brave.Brave -e'
    VisualStudioBuildTools               = 'winget install --id Microsoft.VisualStudio.BuildTools -e'
}

#---------------------------------------------------------------
# Check current principal mode

if (-not (Test-IsAdmin)) {

    Write-Host
    Write-Host "Script must run with administrator privileges: " -NoNewline -ForegroundColor Red
    Write-Host "sudo pwsh -executionpolicy remotesigned -File $($MyInvocation.MyCommand.Definition)" -ForegroundColor Yellow  # https://learn.microsoft.com/en-us/dotnet/api/system.management.automation.invocationinfo?view=powershellsdk-7.4.0

    exit 0
}

#---------------------------------------------------------------
# Powershell Execution Policy

$answer = Read-Host "Are you sure you want to proceed? [yes/no] -> Set Powershell Execution Policy to 'RemoteSigned'"

if ($answer -eq 'yes') {
    Set-ExecutionPolicy -ExecutionPolicy RemoteSigned
}

#---------------------------------------------------------------
# Winget Installations

foreach ($h in $winget.GetEnumerator() ) {

    $answer = Read-Host "Are you sure you want to proceed? [yes/no] -> Install '$($h.Name)'"

    if ($answer -eq 'yes') {
        Invoke-Expression $h.Value
        Write-Host ""
    }
}
