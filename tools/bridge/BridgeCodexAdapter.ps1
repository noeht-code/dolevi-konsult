# B1 adapter only. Not a standalone authorized runner.
function Get-BridgeCodexPrompt {
 param([ValidateSet('Initial','Correction')][string]$Phase)
 if($Phase -ceq 'Initial'){return 'Use apply_patch to create only bridge-pr-smoke.txt containing exactly DOLEVI BRIDGE PR TEST (optional final newline). No shell commands, other edits, commits, pushes, credentials or network. Return BRIDGE PR PASS on success.'}
 return 'Use apply_patch to correct only the existing bridge-pr-smoke.txt to contain exactly DOLEVI BRIDGE PR TEST (optional final newline). No shell commands, other edits, commits, pushes, credentials or network. Return BRIDGE PR PASS on success.'
}
function Test-BridgeCodexEvents {
 param([string[]]$Events,[int]$ExitCode)
 if($ExitCode -ne 0){return $false}
 try{
  $parsed=@($Events|ForEach-Object {ConvertFrom-Json -InputObject $_ -ErrorAction Stop})
  if($parsed.Count -eq 0){return $false}
  foreach($event in $parsed){if($null -eq $event -or $event.type -isnot [string] -or $event.type -match 'failed|error'){return $false}}
  $messages=@($parsed|Where-Object {$_.type -ceq 'item.completed' -and $_.item.type -ceq 'agent_message'})
  if($messages.Count -lt 1 -or $messages[-1].item.text -isnot [string] -or $messages[-1].item.text.Trim() -cne 'BRIDGE PR PASS'){return $false}
  if(@($parsed|Where-Object {$_.type -ceq 'turn.completed'}).Count -ne 1 -or $parsed[-1].type -cne 'turn.completed'){return $false}
  return $true
 }catch{return $false}
}
function Invoke-BridgeCodexAdapter {
 param([string]$Root,[ValidateSet('Initial','Correction')][string]$Phase)
 # Future trusted runner must establish authorization, disposable workspace,
 # exclusive lock, base and scope checks before calling. No publication here.
 $ErrorActionPreference='Stop'
 $dir=Get-Item -LiteralPath $Root -Force
 if(-not $dir.PSIsContainer -or ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Invalid workspace'}
 $prompt=Get-BridgeCodexPrompt $Phase
 $events=@($prompt | codex exec --cd $dir.FullName --sandbox workspace-write --ignore-user-config --ephemeral -c 'windows.sandbox="elevated"' --json -)
 $exitCode=$LASTEXITCODE
 if(-not (Test-BridgeCodexEvents $events $exitCode)){throw 'Codex execution result rejected'}
 # This indicates protocol success only, not a passing independent test.
 return 'CODEX_PROTOCOL_PASS'
}
