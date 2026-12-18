<#
.SYNOPSIS
Установка dist/<tool>/ в папку конфигурации инструмента.

.DESCRIPTION
Правила:
- файлы, которых нет в целевой папке — CREATE;
- файлы, поставленные agent-kit раньше и не изменённые руками — UPDATE;
- чужие или изменённые руками файлы — CONFLICT (пропускаются без -Force; с -Force — OVERWRITE с бэкапом);
- файлы, которые agent-kit ставил раньше, но их больше нет в dist — REMOVE (с бэкапом);
- учёт поставленных файлов хранится в .state/<tool>.json (SHA-256).

.EXAMPLE
.\install.ps1 -Tool antigravity -DryRun
.\install.ps1 -Tool antigravity -Force
#>
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("antigravity", "opencode", "claude", "codex")]
    [string]$Tool,
    [switch]$DryRun,
    [switch]$Force
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$Kit = $PSScriptRoot
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$Targets = @{
    antigravity = Join-Path $HOME ".gemini"
    opencode    = Join-Path $HOME ".config\opencode"
    claude      = Join-Path $HOME ".claude"
    codex       = Join-Path $HOME ".codex"
}

function Get-RelPath([string]$BaseDir, [string]$FullPath) {
    $b = [System.IO.Path]::GetFullPath($BaseDir).TrimEnd('\', '/') + '\'
    $f = [System.IO.Path]::GetFullPath($FullPath)
    if ($f.StartsWith($b, [System.StringComparison]::OrdinalIgnoreCase)) {
        return $f.Substring($b.Length)
    }
    throw "Path '$FullPath' is outside '$BaseDir'"
}

function Get-NormalizedSha256([string]$Path) {
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    if ([Array]::IndexOf($bytes, [byte]13) -ge 0) {
        $list = New-Object System.Collections.Generic.List[byte]($bytes.Length)
        for ($i = 0; $i -lt $bytes.Length; $i++) {
            if ($bytes[$i] -eq 13 -and ($i + 1) -lt $bytes.Length -and $bytes[$i + 1] -eq 10) {
                continue
            }
            $list.Add($bytes[$i])
        }
        $bytes = $list.ToArray()
    }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $hashBytes = $sha.ComputeHash($bytes)
        return ([System.BitConverter]::ToString($hashBytes) -replace '-', '').ToLowerInvariant()
    } finally {
        $sha.Dispose()
    }
}

function Check-AntigravityDuplicates([string]$GeminiRoot) {
    $extraRules = @()
    $candidates = @(
        (Join-Path $GeminiRoot "AGENTS.md"),
        (Join-Path $GeminiRoot "config\GEMINI.md"),
        (Join-Path $GeminiRoot "config\AGENTS.md")
    )
    foreach ($c in $candidates) {
        if (Test-Path $c) { $extraRules += $c }
    }
    $rulesDir = Join-Path $GeminiRoot "config\rules"
    if (Test-Path $rulesDir) {
        Get-ChildItem -Path $rulesDir -Recurse -Filter "*.md" -File | ForEach-Object {
            $extraRules += $_.FullName
        }
    }
    if ($extraRules.Count -gt 0) {
        Write-Output "ВНИМАНИЕ: найдены дополнительные активные файлы правил в ${GeminiRoot}:"
        foreach ($p in $extraRules) {
            Write-Output "  - $p"
        }
    }

    $migratedPluginRules = Join-Path $GeminiRoot "config\plugins\migrated-settings\rules"
    if (Test-Path $migratedPluginRules) {
        Write-Output "Примечание: найден плагин $migratedPluginRules (в T3 Code он не загружается, но при отдельном запуске Antigravity вне T3 Code может дублировать GEMINI.md)."
    }
}

$srcDir = Join-Path $Kit "dist\$Tool"
$dstDir = $Targets[$Tool]

if (-not (Test-Path $srcDir)) {
    throw "Не найден каталог $srcDir — сначала выполните: .\adapters\generate.ps1 -Tool $Tool"
}

$stateDir = Join-Path $Kit ".state"
$stateFile = Join-Path $stateDir "$Tool.json"
$state = @{}
if (Test-Path $stateFile) {
    $rawState = [System.IO.File]::ReadAllText($stateFile, [System.Text.Encoding]::UTF8)
    $parsed = $rawState | ConvertFrom-Json
    if ($null -ne $parsed) {
        foreach ($prop in $parsed.PSObject.Properties) {
            $state[$prop.Name] = [string]$prop.Value
        }
    }
}

$stamp = Get-Date -Format "yyyy-MM-dd_HHmmss"
$backupRoot = Join-Path $Kit "backups\$stamp\$Tool"

$plan = @()
$newState = @{}
$srcRelSet = @{}

$srcFiles = Get-ChildItem -Path $srcDir -Recurse -File | Sort-Object FullName
foreach ($f in $srcFiles) {
    $rel = (Get-RelPath -BaseDir $srcDir -FullPath $f.FullName) -replace '\\', '/'
    $srcRelSet[$rel] = $true
    $targetPath = Join-Path $dstDir ($rel -replace '/', '\')
    $srcHash = Get-NormalizedSha256 $f.FullName

    if (-not (Test-Path $targetPath)) {
        $plan += [pscustomobject]@{ Action = "CREATE"; Rel = $rel; Src = $f.FullName; Dst = $targetPath }
        $newState[$rel] = $srcHash
    } else {
        $dstHash = Get-NormalizedSha256 $targetPath
        if ($dstHash -eq $srcHash) {
            $plan += [pscustomobject]@{ Action = "SAME"; Rel = $rel; Src = $f.FullName; Dst = $targetPath }
            $newState[$rel] = $srcHash
        } elseif ($state.ContainsKey($rel) -and $state[$rel] -eq $dstHash) {
            $plan += [pscustomobject]@{ Action = "UPDATE"; Rel = $rel; Src = $f.FullName; Dst = $targetPath }
            $newState[$rel] = $srcHash
        } elseif ($Force) {
            $plan += [pscustomobject]@{ Action = "OVERWRITE"; Rel = $rel; Src = $f.FullName; Dst = $targetPath }
            $newState[$rel] = $srcHash
        } else {
            $plan += [pscustomobject]@{ Action = "CONFLICT"; Rel = $rel; Src = $f.FullName; Dst = $targetPath }
            if ($state.ContainsKey($rel)) {
                $newState[$rel] = $state[$rel]
            }
        }
    }
}

foreach ($rel in ($state.Keys | Sort-Object)) {
    if ($srcRelSet.ContainsKey($rel)) {
        continue
    }
    $targetPath = Join-Path $dstDir ($rel -replace '/', '\')
    if (Test-Path $targetPath) {
        $dstHash = Get-NormalizedSha256 $targetPath
        if ($dstHash -eq $state[$rel]) {
            $plan += [pscustomobject]@{ Action = "REMOVE"; Rel = $rel; Src = $null; Dst = $targetPath }
        } else {
            $plan += [pscustomobject]@{ Action = "KEEP-MODIFIED"; Rel = $rel; Src = $null; Dst = $targetPath }
            $newState[$rel] = $state[$rel]
        }
    }
}

foreach ($item in $plan) {
    if ($item.Action -ne "SAME") {
        Write-Output ("{0,-13} {1}" -f $item.Action, $item.Dst)
    }
}

$counts = @{}
foreach ($item in $plan) {
    if (-not $counts.ContainsKey($item.Action)) { $counts[$item.Action] = 0 }
    $counts[$item.Action]++
}
$summary = ($counts.Keys | Sort-Object | ForEach-Object { "$_=$($counts[$_])" }) -join ", "
Write-Output "Итого: $summary"

if ($counts.ContainsKey("CONFLICT")) {
    Write-Output "CONFLICT — чужие или изменённые руками файлы пропущены. Для перезаписи с бэкапом запустите с -Force."
}

if ($DryRun) {
    Write-Output "-DryRun: ничего не изменено."
    exit 0
}

$backupCreated = $false
foreach ($item in $plan) {
    if ($item.Action -in @("UPDATE", "OVERWRITE", "REMOVE") -and (Test-Path $item.Dst)) {
        $backupPath = Join-Path $backupRoot ($item.Rel -replace '/', '\')
        $backupDir = Split-Path -Parent $backupPath
        if (-not (Test-Path $backupDir)) {
            New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
        }
        Copy-Item -Path $item.Dst -Destination $backupPath -Force
        $backupCreated = $true
    }

    if ($item.Action -in @("CREATE", "UPDATE", "OVERWRITE")) {
        $parentDir = Split-Path -Parent $item.Dst
        if (-not (Test-Path $parentDir)) {
            New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
        }
        [System.IO.File]::Copy($item.Src, $item.Dst, $true)
    } elseif ($item.Action -eq "REMOVE" -and (Test-Path $item.Dst)) {
        Remove-Item -Path $item.Dst -Force
        $parentDir = Split-Path -Parent $item.Dst
        if ((Test-Path $parentDir) -and ($item.Rel -match '(^|/)skills/')) {
            $remaining = Get-ChildItem -Path $parentDir -Force
            if ($remaining.Count -eq 0) {
                Remove-Item -Path $parentDir -Force
            }
        }
    }
}

if (-not (Test-Path $stateDir)) {
    New-Item -ItemType Directory -Path $stateDir -Force | Out-Null
}
$orderedState = [ordered]@{}
foreach ($k in ($newState.Keys | Sort-Object)) {
    $orderedState[$k] = $newState[$k]
}
$jsonText = $orderedState | ConvertTo-Json -Depth 4
if (-not $jsonText) { $jsonText = "{}" }
$jsonText = ($jsonText -replace "`r`n", "`n").TrimEnd("`n") + "`n"
[System.IO.File]::WriteAllText($stateFile, $jsonText, $Utf8NoBom)

if ($backupCreated) {
    Write-Output "Бэкап: $backupRoot"
}
if ($Tool -eq "antigravity") {
    Check-AntigravityDuplicates -GeminiRoot $dstDir
}
Write-Output "Готово."
