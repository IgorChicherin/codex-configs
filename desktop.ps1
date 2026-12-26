#Requires -Version 7.0
param([switch]$Disable)
$ErrorActionPreference='Stop'
$config=Join-Path $HOME '.codex/config.toml'
$text=[IO.File]::ReadAllText($config)
$base='http://127.0.0.1:18787'
$route='openai_base_url = "'+$base+'/bili/https://chatgpt.com/backend-api/codex"'
$node=(Get-Command node.exe -CommandType Application | Select-Object -First 1).Source
$launcher=Join-Path $PSScriptRoot 'bili-desktop.mjs'
$begin='# codex-configs bili begin'
$end='# codex-configs bili end'
$pattern='(?ms)^# codex-configs bili begin\r?\n.*?^# codex-configs bili end\r?\n?'
$pin='BILI_MCP_PROXY = "'+$base+'"'
$next=[regex]::Replace($text,$pattern,'')
$next=$next.Replace(', '+$pin,'')
if (!$Disable) {
    if ($next -match '(?m)^\s*openai_base_url\s*=|^\[mcp_servers\.bili\]') {throw 'Another routing override or bili registration exists'}
    if (!$next.Contains('env = { PI_BRIDGE_EMBEDDINGS = "1" }')) {throw 'Enable semantic pi_bridge first'}
    if ($launcher.Contains("'") -or $node.Contains("'")) {throw 'Unsupported path'}
    & $node $launcher --check
    if ($LASTEXITCODE) {throw 'Proxy check failed'}
    $next=$next.Replace('env = { PI_BRIDGE_EMBEDDINGS = "1" }','env = { PI_BRIDGE_EMBEDDINGS = "1", '+$pin+' }')
    $next="$begin`n$route`n$end`n"+$next.TrimEnd()+"`n`n$begin`n[mcp_servers.bili]`ncommand = '$node'`nargs = ['$launcher']`nstartup_timeout_sec = 20`n$end`n"
}
if ($next -ceq $text) {return}
$backup=Join-Path $HOME ('.codex/backups/desktop-'+(Get-Date -Format yyyyMMdd-HHmmssfff))
New-Item -ItemType Directory $backup | Out-Null
Copy-Item $config $backup
[IO.File]::WriteAllText($config,$next)
try {
    codex mcp get pi_bridge --json | Out-Null
    if ($LASTEXITCODE) {throw 'Invalid config'}
    if (!$Disable) {
        $entry=codex mcp get bili --json | ConvertFrom-Json
        if ($LASTEXITCODE -or $entry.transport.args[0] -ne $launcher) {throw 'Bili registration failed'}
    }
} catch {
    [IO.File]::WriteAllText($config,$text)
    throw
}
Write-Output "Updated Codex routing. Backup $backup"
