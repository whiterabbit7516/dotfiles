if ($null -ne $(Get-Command code -ErrorAction SilentlyContinue)) {
  Set-Alias -Name vscode -Value 'code'
}
elseif ($null -ne $(Get-Command code-insiders -ErrorAction SilentlyContinue)) {
  Set-Alias -Name vscode -Value 'code-insiders'
}
