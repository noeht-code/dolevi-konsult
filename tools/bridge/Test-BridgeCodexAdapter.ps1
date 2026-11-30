$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeCodexAdapter.ps1')
function Check($Condition,$Name){if(-not $Condition){throw "$Name failed"};Write-Host "$Name PASS"}
$initial=Get-BridgeCodexPrompt Initial
$correction=Get-BridgeCodexPrompt Correction
Check ($initial.Contains('create only bridge-pr-smoke.txt')) 'Initial fixed prompt'
Check ($correction.Contains('correct only the existing bridge-pr-smoke.txt')) 'Correction fixed prompt'
Check ($initial -cne $correction) 'Distinct prompts'
Check ($initial.Contains('No shell commands') -and $correction.Contains('No shell commands')) 'Fixed restrictions'
$msg='{"type":"item.completed","item":{"type":"agent_message","text":"BRIDGE PR PASS"}}'
$end='{"type":"turn.completed"}'
Check (Test-BridgeCodexEvents @($msg,$end) 0) 'Valid event stream'
Check (-not (Test-BridgeCodexEvents @($msg,$end) 1)) 'Nonzero exit'
Check (-not (Test-BridgeCodexEvents @() 0)) 'Empty stream'
Check (-not (Test-BridgeCodexEvents @('not json',$msg,$end) 0)) 'Malformed JSON'
Check (-not (Test-BridgeCodexEvents @($msg) 0)) 'Missing completion'
Check (-not (Test-BridgeCodexEvents @($msg,$end,$end) 0)) 'Duplicate completion'
Check (-not (Test-BridgeCodexEvents @($msg,'{"type":"error"}',$end) 0)) 'Error event'
Check (-not (Test-BridgeCodexEvents @($msg,'{"type":"turn.failed"}',$end) 0)) 'Failed event'
Check (-not (Test-BridgeCodexEvents @($end) 0)) 'Missing message'
Check (-not (Test-BridgeCodexEvents @($msg.Replace('BRIDGE PR PASS','OTHER'),$end) 0)) 'Wrong message'
Check (-not (Test-BridgeCodexEvents @($end,$msg) 0)) 'Completion not final'
Write-Host 'CODEX ADAPTER TESTS PASS'
