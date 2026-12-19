$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'BridgeTaskValidator.ps1')
$base='a'*40
$body='{"schema":"dolevi-task-2","taskId":"BRIDGE-42","mode":"v060-fixture","base":"'+$base+'","scope":"bridge-pr-smoke.txt","fileContent":"DOLEVI BRIDGE PR TEST"}'
$count=0
function Check($ok,$name){if(-not $ok){throw $name};$script:count++;Write-Host "PASS: $name"}
function Reject([scriptblock]$action){try{& $action|Out-Null;return $false}catch{return $true}}
function Validate($b){Get-BridgeTaskIdentity 42 'noeht-code/dolevi-konsult' 'noeht-code' OPEN $b $base}
$r=Validate $body
Check ($r.issue -eq 42 -and $r.base -ceq $base -and $r.mode -ceq 'v060-fixture') 'Valid normal task'
Check ((Validate ($body.Replace('v060-fixture','v060-fixture-injected'))).mode -ceq 'v060-fixture-injected') 'Explicit injected mode'
Check ((Validate (" `r`n"+$body)).taskHash -cne $r.taskHash) 'Whitespace changes exact body hash'
$sha=[Security.Cryptography.SHA256]::Create()
try{$expected=[BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($body))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}
Check ($r.taskHash -ceq $expected) 'Exact UTF8 SHA256'
Check (Reject {Get-BridgeTaskIdentity 43 'noeht-code/dolevi-konsult' 'noeht-code' OPEN $body $base}) 'Wrong issue'
Check (Reject {Get-BridgeTaskIdentity 42 'other/repo' 'noeht-code' OPEN $body $base}) 'Wrong repository'
Check (Reject {Get-BridgeTaskIdentity 42 'noeht-code/dolevi-konsult' 'other' OPEN $body $base}) 'Wrong author'
Check (Reject {Get-BridgeTaskIdentity 42 'noeht-code/dolevi-konsult' 'noeht-code' CLOSED $body $base}) 'Closed issue'
Check (Reject {Get-BridgeTaskIdentity 42 'noeht-code/dolevi-konsult' 'noeht-code' OPEN $body ('b'*40)}) 'Stale base'
$cases=[ordered]@{
 'Legacy schema'=$body.Replace('dolevi-task-2','dolevi-task-1')
 'Unknown mode'=$body.Replace('v060-fixture','pr-pilot')
 'Wrong scope'=$body.Replace('bridge-pr-smoke.txt','app.js')
 'Traversal scope'=$body.Replace('bridge-pr-smoke.txt','../bridge-pr-smoke.txt')
 'Wrong content'=$body.Replace('DOLEVI BRIDGE PR TEST','WRONG')
 'Duplicate field'=$body.Insert(1,'"schema":"dolevi-task-2",')
 'Case variant field'=$body.Replace('"schema"','"Schema"')
 'Unknown field'=$body.Insert(1,'"extra":"value",')
 'Missing field'=$body.Replace(',"fileContent":"DOLEVI BRIDGE PR TEST"','')
 'Escaped key'=$body.Replace('schema','sch\u0065ma')
 'Trailing comma'=$body.Insert($body.Length-1,',')
 'Trailing text'=$body+' extra'
 'Markdown wrapper'='~~~'+$body+'~~~'
 'Array wrapper'='['+$body+']'
 'Nonstring field'=$body.Replace('"BRIDGE-42"','42')
 'Oversized body'=(' '*4097)+$body
 'Uppercase base'=$body.Replace($base,$base.ToUpperInvariant())
 'Empty body'=''
}
foreach($name in $cases.Keys){$candidate=$cases[$name];Check (Reject {Validate $candidate}) $name}
Write-Host "TASK VALIDATOR TESTS PASS: $count"
