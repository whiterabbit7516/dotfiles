#########################################
# shared
#########################################
. "$PSScriptRoot/shared.ps1"
#########################################
# locals
#########################################
# separator windows that segregate the window list into groups
$tmux_separator_windows = @('⚫⚫⚫⚫', '⚫⚫⚫⚫🟢🟢🟢🟢', '🟢🟢🟢🟢🟡🟡🟡🟡', '🟡🟡🟡🟡🟠🟠🟠🟠', '🟠🟠🟠🟠🔵🔵🔵🔵', '🔵🔵🔵🔵⚪⚪⚪⚪', '⚪⚪⚪⚪');
#########################################
# Edit-TmuxConfig
#########################################
function Edit-TmuxConfig {
  code -r $HOME/.tmux.conf;
}
#########################################
# Start-TmuxSession
#########################################
function Start-TmuxSession {
  if (-not (Get-Command tmux -ErrorAction SilentlyContinue)) {
    Write-Warning "tmux is not available on PATH";
    return;
  }
  $server_running = $true;
  try {
    Invoke-Native tmux -- list-sessions 2>&1 | Out-Null;
  }
  catch {
    $server_running = $false;
  }
  if (-not $server_running) {
    Invoke-Native tmux -- new-session;
    return;
  }
  if ([string]::IsNullOrWhiteSpace($ENV:TMUX)) {
    Invoke-Native tmux -- attach-session;
    return;
  }
  # already inside tmux; attach-session would fail in nested mode
  $target = (Invoke-Native tmux -- list-sessions -F '#S' | Select-Object -First 1);
  if ([string]::IsNullOrWhiteSpace($target)) {
    Write-Warning "no tmux session found to switch to";
    return;
  }
  Invoke-Native tmux -- switch-client -t $target;
}
#########################################
# Initialize-TmuxWindows
#########################################
function Initialize-TmuxWindows {
  if (-not (Get-Command tmux -ErrorAction SilentlyContinue)) {
    Write-Warning "tmux is not available on PATH";
    return;
  }
  if ([string]::IsNullOrWhiteSpace($ENV:TMUX)) {
    Write-Warning "must be inside tmux to initialize windows";
    return;
  }
  try {
    Invoke-Native tmux -- list-sessions 2>&1 | Out-Null;
  }
  catch {
    Write-Warning "tmux server is not running";
    return;
  }
  $existing = @(Invoke-Native tmux -- list-windows -F '#{window_name}');
  $tmux_separator_windows | Where-Object { $existing -notcontains $_ } | ForEach-Object {
    $window_id = Invoke-Native tmux -- new-window -n $_ -P -F '#{window_id}';
    Invoke-Native tmux -- clock-mode -t $window_id;
    Invoke-Native tmux -- select-pane -t $window_id -d;
  }
}
function Get-TmuxNaturalKey {
  param([string]$Name)
  $key = '';
  foreach ($chunk in [regex]::Matches($Name.ToLowerInvariant(), '\d+|\D+')) {
    if ($chunk.Value -match '^\d+$') { $key += $chunk.Value.PadLeft(12, '0'); } else { $key += $chunk.Value; }
  }
  return $key;
}
# ordinal rather than culture-aware, so sorting and inserting always agree
function Compare-TmuxWindowName {
  param([string]$A, [string]$B)
  return [string]::CompareOrdinal((Get-TmuxNaturalKey $A), (Get-TmuxNaturalKey $B));
}
# every separator must exist exactly once, in order, or the groups can't be trusted; $null (after a warning) when they aren't
function Get-TmuxSeparators {
  param([object[]]$Windows)
  $separators = @();
  foreach ($name in $tmux_separator_windows) {
    $found = @($Windows | Where-Object { $_.Name -ceq $name });
    if ($found.Count -ne 1) {
      Write-Warning "tmux groups are malformed: expected one '$name' separator, found $($found.Count)";
      return $null;
    }
    $separators += $found[0];
  }
  for ($i = 1; $i -lt $separators.Count; $i++) {
    if ($separators[$i].Index -le $separators[$i - 1].Index) {
      Write-Warning "tmux groups are malformed: separator '$($separators[$i].Name)' is not after '$($separators[$i - 1].Name)'";
      return $null;
    }
  }
  return ,$separators;
}
#########################################
# Sort-TmuxWindows
#########################################
function Sort-TmuxWindows {
  # windows in these groups (indexes into $tmux_separator_windows: green, yellow, orange, blue) are kept sorted by name
  $tmux_sorted_groups = @(1, 2, 3, 4);
  # park the closing ⚪⚪⚪⚪ separator at this index
  $tmux_closing_separator_index = 1000;
  if (-not (Get-Command tmux -ErrorAction SilentlyContinue)) {
    Write-Warning "tmux is not available on PATH";
    return;
  }
  if ([string]::IsNullOrWhiteSpace($ENV:TMUX)) {
    Write-Warning "must be inside tmux to sort windows";
    return;
  }
  try {
    Invoke-Native tmux -- list-sessions 2>&1 | Out-Null;
  }
  catch {
    Write-Warning "tmux server is not running";
    return;
  }
  # non-ASCII rather than \p{So}: .NET regex matches UTF-16 units, so astral emoji never match a symbol class
  function Test-TmuxSeparator {
    param([string]$Name)
    return ($tmux_separator_windows -contains $Name) -or (($Name -match '[^\x00-\x7F]') -and ($Name -notmatch '[\p{L}\p{N}]'));
  }
  # stable insertion sort: equal names keep their current order
  function Sort-TmuxWindowList {
    param([object[]]$Windows)
    $sorted = [System.Collections.Generic.List[object]]::new();
    foreach ($window in $Windows) {
      $at = $sorted.Count;
      while (($at -gt 0) -and ((Compare-TmuxWindowName $sorted[$at - 1].Name $window.Name) -gt 0)) { $at--; }
      $sorted.Insert($at, $window);
    }
    return $sorted.ToArray();
  }

  $session = Invoke-Native tmux -- display-message -p '#S';
  $windows = @(Invoke-Native tmux -- list-windows -t $session -F '#{window_id}|#{window_index}|#{window_active}|#{window_name}' | ForEach-Object {
    $id, $index, $active, $name = $_ -split '\|', 4;
    [pscustomobject]@{ Id = $id; Index = [int]$index; Name = $name; IsSeparator = (Test-TmuxSeparator $name); IsActive = ($active -eq '1'); };
  } | Sort-Object Index);
  if ($null -eq (Get-TmuxSeparators $windows)) {
    return;
  }

  # sort each run of windows between separators, but only in the sorted groups; other runs and the separators keep their order
  $ordered = [System.Collections.Generic.List[object]]::new();
  $group = [System.Collections.Generic.List[object]]::new();
  $group_id = -1; # index of the last known separator seen, i.e. which group the current run belongs to
  $flush_group = {
    $run = if ($tmux_sorted_groups -contains $group_id) { @(Sort-TmuxWindowList $group.ToArray()) } else { $group.ToArray() };
    foreach ($member in $run) { $ordered.Add($member); }
    $group.Clear();
  };
  foreach ($window in $windows) {
    if (-not $window.IsSeparator) {
      $group.Add($window);
      continue;
    }
    & $flush_group;
    $ordered.Add($window);
    $known = [array]::IndexOf($tmux_separator_windows, $window.Name);
    if ($known -ge 0) { $group_id = $known; }
  }
  & $flush_group;

  # the black separator goes first, so windows that landed before it join the black group
  $black = $ordered | Where-Object { $_.Name -ceq $tmux_separator_windows[0] };
  [void]$ordered.Remove($black);
  $ordered.Insert(0, $black);

  # the closing separator goes last, so windows that landed after it join the white group
  $closing = $ordered | Where-Object { $_.Name -ceq $tmux_separator_windows[-1] };
  [void]$ordered.Remove($closing);
  $ordered.Add($closing);
  for ($i = 0; $i -lt $ordered.Count; $i++) {
    $ordered[$i] | Add-Member -NotePropertyName NewIndex -NotePropertyValue $i -Force;
  }
  # park it far out, so new-window (which takes the lowest free index) fills the gap inside the white group
  $closing.NewIndex = [math]::Max($tmux_closing_separator_index, $closing.NewIndex);
  $moved = @($ordered | Where-Object { $_.Index -ne $_.NewIndex });
  if ($moved.Count -eq 0) {
    Write-Host "tmux windows are already sorted";
    return;
  }

  # park above the occupied range in final order, then bring each back down so no move lands on a taken index
  $active_id = ($windows | Where-Object IsActive).Id;
  $staging = (($windows.Index | Measure-Object -Maximum).Maximum) + 1000;
  for ($i = 0; $i -lt $ordered.Count; $i++) {
    Invoke-Native tmux -- move-window -d -s $ordered[$i].Id -t "${session}:$($staging + $i)";
  }
  foreach ($window in $ordered) {
    Invoke-Native tmux -- move-window -d -s $window.Id -t "${session}:$($window.NewIndex)";
  }
  Invoke-Native tmux -- select-window -t $active_id;
  Write-Host "sorted $($ordered.Count) tmux windows, $($moved.Count) moved";
}
#########################################
# Throw-TmuxWindow
#########################################
function Throw-TmuxWindow {
  param(
    [Parameter(Position = 0)]
    [ValidateSet('toggle', 'black', 'green', 'yellow', 'orange', 'blue', 'white')]
    [string]$TargetGroup = 'toggle',
    [string]$WindowId # defaults to the window of the current pane
  )
  if (-not (Get-Command tmux -ErrorAction SilentlyContinue)) {
    Write-Warning "tmux is not available on PATH";
    return;
  }
  if ([string]::IsNullOrWhiteSpace($ENV:TMUX)) {
    Write-Warning "must be inside tmux to throw a window";
    return;
  }
  try {
    Invoke-Native tmux -- list-sessions 2>&1 | Out-Null;
  }
  catch {
    Write-Warning "tmux server is not running";
    return;
  }
  $pane_target = if (-not [string]::IsNullOrWhiteSpace($WindowId)) { @('-t', $WindowId) } elseif (-not [string]::IsNullOrWhiteSpace($ENV:TMUX_PANE)) { @('-t', $ENV:TMUX_PANE) } else { @() };
  $session, $current_id = (Invoke-Native tmux -- display-message -p @pane_target '#{session_name}|#{window_id}') -split '\|', 2;
  $windows = @(Invoke-Native tmux -- list-windows -t $session -F '#{window_id}|#{window_index}|#{window_name}' | ForEach-Object {
    $id, $index, $name = $_ -split '\|', 3;
    [pscustomobject]@{ Id = $id; Index = [int]$index; Name = $name; };
  } | Sort-Object Index);

  $separators = Get-TmuxSeparators $windows;
  if ($null -eq $separators) {
    return;
  }

  $current = $windows | Where-Object { $_.Id -eq $current_id };
  if ($null -eq $current) {
    Write-Warning "could not find the current tmux window ($current_id)";
    return;
  }
  # group i sits between separators i and i + 1
  $group_colours = @('⚫', '🟢', '🟡', '🟠', '🔵', '⚪');
  $group = -1;
  for ($i = 0; $i -lt $group_colours.Count; $i++) {
    if (($current.Index -gt $separators[$i].Index) -and ($current.Index -lt $separators[$i + 1].Index)) {
      $group = $i;
      break;
    }
  }
  if ($group -lt 0) {
    Write-Warning "current tmux window '$($current.Name)' is not in the black, green, yellow, orange, blue or white group";
    return;
  }
  # toggle: green goes to yellow, every other group goes to green
  $target = if ($TargetGroup -ne 'toggle') { [array]::IndexOf(@('black', 'green', 'yellow', 'orange', 'blue', 'white'), $TargetGroup) } elseif ($group -eq 1) { 2 } else { 1 };
  if ($target -eq $group) {
    return;
  }
  $from, $to, $open, $close = $group_colours[$group], $group_colours[$target], $separators[$target], $separators[$target + 1];

  # sorted position in the destination group: before the first window that sorts after this one, else before the separator that closes it
  $before = $windows | Where-Object { ($_.Index -gt $open.Index) -and ($_.Index -lt $close.Index) -and ((Compare-TmuxWindowName $_.Name $current.Name) -gt 0) } | Select-Object -First 1;
  if ($null -eq $before) {
    $before = $close;
  }
  Invoke-Native tmux -- move-window -b -s $current.Id -t $before.Id;
  # Write-Host "moved '$($current.Name)' $from ➔ $to";
}
#########################################
# Store-TmuxCommand
#########################################
function Store-TmuxCommand {
  param(
    [Parameter(Mandatory = $true, HelpMessage = "command to be executed")]
    [ValidateNotNullOrWhiteSpace()]
    [string]$Command,
    [Parameter(Mandatory = $false, HelpMessage = "store the command without executing it")]
    [switch]$NoExecute
  )
  if (-not (Get-Command tmux -ErrorAction SilentlyContinue)) {
    Write-Warning "tmux is not available on PATH";
    return;
  }
  try {
    Invoke-Native tmux -- list-sessions 2>&1 | Out-Null;
  }
  catch {
    Write-Warning "tmux server is not running";
    return;
  }
  $location = Get-Location | Select-Object -ExpandProperty Path;
  $pane_title = "$location · $Command"; # store the cwd & cmd in pane_title
  $pane_target = if ([string]::IsNullOrWhiteSpace($ENV:TMUX_PANE)) { @() } else { @('-t', $ENV:TMUX_PANE) }; # the calling pane, not the active one
  Invoke-Native tmux -- select-pane @pane_target -T $pane_title;
  if (-not $NoExecute) {
    Invoke-Expression $Command;
  }
}
Set-Alias -Name sb -Value 'Store-TmuxCommand';
#########################################
# Restore-TmuxCommand
#########################################
function Restore-TmuxCommand {
  if (-not (Get-Command tmux -ErrorAction SilentlyContinue)) {
    Write-Warning "tmux is not available on PATH";
    return;
  }
  try {
    Invoke-Native tmux -- list-sessions 2>&1 | Out-Null;
  }
  catch {
    Write-Warning "tmux server is not running";
    return;
  }
  $pane_target = if ([string]::IsNullOrWhiteSpace($ENV:TMUX_PANE)) { @() } else { @('-t', $ENV:TMUX_PANE) }; # the calling pane, not the active one
  $pane_title = Invoke-Native tmux -- display-message -p @pane_target '#{pane_title}'; # restore the cwd & cmd from pane_title
  if ([string]::IsNullOrWhiteSpace($pane_title)) {
    Write-Warning "pane title is empty; nothing to restore";
    return;
  }
  $parts = $pane_title.Trim() -split ' \· ', 2; # parse out the location and command
  if ($parts.Count -ne 2) {
    Write-Warning "pane title is not in the expected '<location> · <command>' format: $pane_title";
    return;
  }
  $location, $Command = $parts;
  if ([string]::IsNullOrWhiteSpace($location) -or [string]::IsNullOrWhiteSpace($Command)) {
    Write-Warning "parsed an empty location or command from pane title: $pane_title";
    return;
  }
  if (-not (Test-Path -LiteralPath $location)) {
    Write-Warning "parsed location does not exist: $location";
    return;
  }
  Set-Location -LiteralPath $location;
  Invoke-Expression $Command;
}
Set-Alias -Name rb -Value 'Restore-TmuxCommand';
#########################################
# Get-TmuxPaneId
#########################################
function Get-TmuxPaneId {
  if (-not (Get-Command tmux -ErrorAction SilentlyContinue)) {
    Write-Warning "tmux is not available on PATH";
    return;
  }
  try {
    Invoke-Native tmux -- list-sessions 2>&1 | Out-Null;
  }
  catch {
    Write-Warning "tmux server is not running";
    return;
  }
  $pane_target = if ([string]::IsNullOrWhiteSpace($ENV:TMUX_PANE)) { @() } else { @('-t', $ENV:TMUX_PANE) }; # the calling pane, not the active one
  $pane_id = Invoke-Native tmux -- display-message -p @pane_target '#{session_id}:#{window_id}.#{pane_id}'
  if ([string]::IsNullOrWhiteSpace($pane_id)) {
    Write-Warning "failed to retrieve pane id";
    return;
  }
  return $pane_id;
}
#########################################
# Copy-TmuxPaneId
#########################################
function Copy-TmuxPaneId {
  $pane_id = Get-TmuxPaneId;
  if ([string]::IsNullOrWhiteSpace($pane_id)) {
    return;
  }
  Invoke-Native tmux -- set-buffer -wb "pane_id" $pane_id;
  Invoke-Native tmux -- set-buffer $pane_id;
  Write-Host "pane id copied: $($PSStyle.Bold)$pane_id$($PSStyle.Reset)";
  Invoke-Native tmux -- display-message -d 2000 "#[nobold]pane id copied: #[bold]$($pane_id.Replace('%', '%%'))#[default]"; # display-message runs strftime, so %<n> must be escaped
}
Set-Alias -Name ct -Value 'Copy-TmuxPaneId';
#########################################
# Copy-Location
#########################################
function Copy-Location {
  if (-not (Get-Command tmux -ErrorAction SilentlyContinue)) {
    Write-Warning "tmux is not available on PATH";
    return;
  }
  try {
    Invoke-Native tmux -- list-sessions 2>&1 | Out-Null;
  }
  catch {
    Write-Warning "tmux server is not running";
    return;
  }
  $location = Get-Location | Select-Object -ExpandProperty Path;
  Invoke-Native tmux -- set-buffer -wb "location" $location;
  Invoke-Native tmux -- set-buffer $location;
  Write-Host "path copied: $($PSStyle.Bold)$location$($PSStyle.Reset)";
  Invoke-Native tmux -- display-message -d 2000 "#[nobold]path copied: #[bold]$($location.Replace('#', '##').Replace('%', '%%'))#[default]"; # display-message expands #-formats and runs strftime
}
Set-Alias -Name cl -Value 'Copy-Location';
#########################################
# Fix-TmuxResurrect
#########################################
function Fix-TmuxResurrect {
  # same lookup as tmux-resurrect's helpers.sh: @resurrect-dir, else ~/.tmux/resurrect if it exists, else the XDG data dir
  $dir = $null;
  if (Get-Command tmux -ErrorAction SilentlyContinue) {
    try {
      $dir = Invoke-Native tmux -- show-option -gqv '@resurrect-dir' 2>$null;
    }
    catch {
      $dir = $null;
    }
  }
  if ([string]::IsNullOrWhiteSpace($dir)) {
    $data_home = if ([string]::IsNullOrWhiteSpace($ENV:XDG_DATA_HOME)) { "$HOME/.local/share" } else { $ENV:XDG_DATA_HOME };
    $dir = if (Test-Path -LiteralPath "$HOME/.tmux/resurrect" -PathType Container) { "$HOME/.tmux/resurrect" } else { "$data_home/tmux/resurrect" };
  }
  $dir = $dir.Replace('$HOME', $HOME).Replace('$HOSTNAME', [System.Net.Dns]::GetHostName()).Replace('~', $HOME);
  $last = Join-Path $dir 'last';
  $link = Get-Item -LiteralPath $last -Force -ErrorAction SilentlyContinue;
  if ($null -eq $link -or [string]::IsNullOrWhiteSpace($link.Target)) {
    Write-Warning "no tmux-resurrect 'last' symlink in $dir";
    return;
  }

  $target = if ([System.IO.Path]::IsPathRooted($link.Target)) { $link.Target } else { Join-Path $dir $link.Target };
  $current = Get-Item -LiteralPath $target -ErrorAction SilentlyContinue;
  if (($null -ne $current) -and ($current.Length -gt 0)) {
    Write-Host "last tmux-resurrect save is fine: $($current.Name)";
    return;
  }

  # the timestamp in the name sorts chronologically, unlike mtime which a copy or touch can change
  $saves = @(Get-ChildItem -LiteralPath $dir -Filter 'tmux_resurrect_*.txt' -File | Sort-Object Name -Descending);
  $good = $saves | Where-Object { $_.Length -gt 0 } | Select-Object -First 1;
  if ($null -eq $good) {
    Write-Warning "last tmux-resurrect save $($link.Target) is empty or missing, and there is no non-empty save to fall back to";
    return;
  }
  # relative target, as tmux-resurrect writes it
  Invoke-Native ln -- -sfn $good.Name $last;
  Write-Host "last tmux-resurrect save $($link.Target) is empty or missing; repointed last to $($good.Name)";

  $empty = @($saves | Where-Object { $_.Length -eq 0 });
  foreach ($file in $empty) {
    Remove-Item -LiteralPath $file.FullName;
    Write-Host "deleted empty save $($file.Name)";
  }
}
