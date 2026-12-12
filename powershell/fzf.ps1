$ENV:FZF_ALT_C_COMMAND = @'
Get-ChildItem -Directory -Recurse -ErrorAction SilentlyContinue |
  Where-Object {
    $_.FullName -notmatch '[/\\](bin|obj|node_modules|\.git)([/\\]|$)'
  } |
  Select-Object -ExpandProperty FullName
'@
Import-Module PSFzf -ArgumentList 'Ctrl+t', 'Ctrl+r' -ErrorAction SilentlyContinue;
# Set-PSReadLineKeyHandler -Key Tab -ScriptBlock { Invoke-FzfTabCompletion }
Set-Alias -Name fe -Value 'Invoke-FuzzyEdit';
Set-Alias -Name fd -Value 'Invoke-FuzzySetLocation';
Set-Alias -Name fh -Value 'Invoke-FuzzyHistory';
