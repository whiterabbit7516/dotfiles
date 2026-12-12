#########################################
# shared
#########################################
. "$PSScriptRoot/shared.ps1"
#########################################
# aliases
#########################################
function New-Directory { New-Item -Path $args[0] -ItemType Directory };
Set-Alias -Name nd -Value New-Directory;
function Get-Random4 { Get-Random -Minimum 1000 -Maximum 10000 };
Set-Alias -Name gr -Value Get-Random4;
#########################################
# environment variables
#########################################
. "$PSScriptRoot/env.ps1"
#########################################
# argument completers
#########################################
# # https://www.dennisroche.com/aws-cli-on-windows/ 
# Register-ArgumentCompleter -Native -CommandName aws -ScriptBlock {
#   param($commandName, $wordToComplete, $cursorPosition)
#   $ENV:COMP_LINE=$wordToComplete
#   $ENV:COMP_POINT=$cursorPosition
#   aws_completer "$wordToComplete" $cursorPosition | ForEach-Object {
#       [System.Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_)
#   }
# }
#########################################
# PSReadLine
#########################################
. "$PSScriptRoot/psreadline.ps1"
#########################################
# PowerShell Profile
#########################################
function Edit-PSProfile {
  $filepath = $PROFILE.CurrentUserAllHosts;
  Write-Host "opening file $filepath ...";
  code -r $filepath;
};
function Reload-PSProfile {
  . $PROFILE.CurrentUserAllHosts;
};
#########################################
# tmux 
#########################################
. "$PSScriptRoot/tmux.ps1"
#########################################
# fzf
#########################################
. "$PSScriptRoot/fzf.ps1"
#########################################
# dotenv
#########################################
Import-Module pwsh-dotenv -ErrorAction SilentlyContinue;
#########################################
# vscode
#########################################
. "$PSScriptRoot/vscode.ps1"
#########################################
# colors
#########################################
# [System.Enum]::GetValues("ConsoleColor") | foreach-object {write-host $_ -ForegroundColor $_}
$Host.UI.RawUI.ForegroundColor = "DarkGray";
$PSStyle.FileInfo.Directory = $PSStyle.Foreground.Blue;
# doesnt work on mac
# $PSStyle.Formatting.CustomTableHeaderLabel = $PSStyle.Foreground.BrightGreen;
#########################################
# prompt
#########################################
. "$PSScriptRoot/prompt.ps1"
#########################################
# .local/powershell/profile.ps1
#########################################
if (Test-Path ~/.local/dotfiles/powershell/profile.ps1) {
  Write-Information "Reading ~/.local/dotfiles/powershell/profile.ps1";
  Invoke-Expression -Command ~/.local/dotfiles/powershell/profile.ps1;
}
