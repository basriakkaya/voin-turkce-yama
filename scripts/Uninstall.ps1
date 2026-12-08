param([string]$GamePath)
$ErrorActionPreference = 'Stop'
try {
    . (Join-Path $PSScriptRoot 'Patch.ps1')
    Invoke-VoinPatch -Mode Uninstall -GamePath $GamePath
} catch {
    Write-Host ('Kaldırma durdu: ' + $_.Exception.Message) -ForegroundColor Red
    exit 1
}
