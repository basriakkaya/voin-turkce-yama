param([string]$GamePath)
$ErrorActionPreference = 'Stop'
try {
    . (Join-Path $PSScriptRoot 'Patch.ps1')
    Invoke-VoinPatch -Mode Install -GamePath $GamePath
} catch {
    Write-Host ('Kurulum durdu: ' + $_.Exception.Message) -ForegroundColor Red
    exit 1
}
