# Requires PowerShell 7
#Requires -Version 7.0
param([string]$Root = $HOME, [switch]$SkillsOnly, [switch]$Semantic)
$ErrorActionPreference = 'Stop'
$codexHome = Join-Path $Root '.codex'
$skills = Join-Path $Root '.agents/skills'
$utf8 = [Text.UTF8Encoding]::new($false)
$backup = Join-Path $codexHome ("backups/codex-configs-" + (Get-Date -Format yyyyMMdd-HHmmssfff))
function Save-Original($file, $name) {
    if (Test-Path -LiteralPath $file) {
        New-Item -ItemType Directory -Force $backup | Out-Null
        Copy-Item -LiteralPath $file -Destination (Join-Path $backup $name)
    }
}
if (!$SkillsOnly) {
    if ($Root -ne $HOME -or ($env:CODEX_HOME -and $env:CODEX_HOME -ne $codexHome)) { throw 'Full install requires the default Codex home.' }
    $config = Join-Path $codexHome 'config.toml'
    $toml = (Test-Path $config) ? (Get-Content $config -Raw) : ''
    if (!$toml.Contains('[plugins."ponytail@ponytail"]')) {
        Save-Original $config 'config.toml'
        if (!$toml.Contains('[marketplaces.ponytail]')) {
            codex plugin marketplace add DietrichGebert/ponytail
            if ($LASTEXITCODE) {throw 'Could not add Ponytail marketplace'}
        }
        codex plugin add ponytail@ponytail
        if ($LASTEXITCODE) {throw 'Could not install Ponytail'}
    }
    foreach ($group in @(
        @{repo='mattpocock/skills'; names=@('grilling','domain-modeling','grill-me','grill-with-docs')},
        @{repo='lucasmeijer/lucas-skills'; names=@('lplan')}
    )) {
        foreach ($name in $group.names) {
            if (!(Test-Path "$skills/$name/SKILL.md")) {
                npx.cmd --yes skills add $group.repo --global --agent codex --skill $name --yes
                if ($LASTEXITCODE -or !(Test-Path "$skills/$name/SKILL.md")) {throw "Missing skill $name"}
            }
        }
    }
}
New-Item -ItemType Directory -Force $codexHome,$skills | Out-Null
foreach ($skill in Get-ChildItem "$PSScriptRoot/skills" -Directory) {
    $target = Join-Path $skills $skill.Name
    if (Test-Path -LiteralPath $target) {
        foreach ($file in Get-ChildItem $skill.FullName -File) {
            $dest = Join-Path $target $file.Name
            if ((Test-Path $dest) -and (Get-FileHash $dest).Hash -ne (Get-FileHash $file.FullName).Hash) {throw "Preserving conflicting file $dest"}
        }
    }
    New-Item -ItemType Directory -Force $target | Out-Null
    foreach ($file in Get-ChildItem $skill.FullName -File) {
        if (!(Test-Path (Join-Path $target $file.Name))) {Copy-Item -LiteralPath $file.FullName -Destination $target}
    }
}
$path = Join-Path $codexHome 'AGENTS.md'
$before = (Test-Path $path) ? [IO.File]::ReadAllText($path) : ''
$block = [IO.File]::ReadAllText("$PSScriptRoot/defaults.md").Trim()
$pattern = '(?s)<!-- codex-configs:start -->.*?<!-- codex-configs:end -->'
if ($before -match $pattern) {
    $after = [regex]::Replace($before,$pattern,{param($m) $block})
} elseif ($before.Contains('<!-- codex-configs:')) {throw 'Incomplete managed block'}
else { $after = $before + $(if ($before) {"`n`n"}) + $block + "`n" }
if ($before -cne $after) {
    Save-Original $path 'AGENTS.md'
    [IO.File]::WriteAllText($path,$after,$utf8)
}
Write-Output "Configured $path and $skills"
if (!$SkillsOnly) {
    $bridge = Join-Path $PSScriptRoot 'bridge.mjs'
    if (!(Test-Path $bridge)) {throw 'Missing bridge.mjs'}
    $current = Get-Content $config -Raw
    if (!$current.Contains('[mcp_servers.pi_bridge]')) {
        Save-Original $config 'before-bridge.toml'
        $node = (Get-Command node.exe -CommandType Application | Select-Object -First 1).Source
        codex mcp add pi_bridge -- $node $bridge
        if ($LASTEXITCODE) {throw 'Could not register pi_bridge'}
    } else {
        $entry = codex mcp get pi_bridge --json | ConvertFrom-Json
        if (!$entry.enabled -or $entry.transport.args[0] -ne $bridge) {throw 'Existing pi_bridge has a different path or is disabled. Check codex mcp get pi_bridge.'}
    }
}
if ($Semantic -and !$SkillsOnly) { & "$PSScriptRoot/enable-semantic.ps1" }
if (!$SkillsOnly) {
    $agentsDir = Join-Path $codexHome 'agents'
    New-Item -ItemType Directory -Force $agentsDir | Out-Null
    foreach ($profile in Get-ChildItem "$PSScriptRoot/agents" -Filter '*.toml' -File) {
        $dest = Join-Path $agentsDir $profile.Name
        if (Test-Path -LiteralPath $dest) {
            if ((Get-FileHash $dest).Hash -eq (Get-FileHash $profile.FullName).Hash) {continue}
            Save-Original $dest $profile.Name
        }
        Copy-Item -LiteralPath $profile.FullName -Destination $dest
    }
}
