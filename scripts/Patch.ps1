[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$script:PackageRoot = Split-Path -Parent $PSScriptRoot
$script:FontNames = @('AveriaSerifLibre-Bold.ufont', 'AveriaSerifLibre-BoldItalic.ufont', 'AveriaSerifLibre-Regular.ufont', 'Glory.ufont')
$script:PatchNames = @('VOIN-Windows_99_TR_P.pak', 'VOIN-Windows_99_TR_P.utoc', 'VOIN-Windows_99_TR_P.ucas')

function Assert-VoinClosed {
    if (Get-Process -Name 'VOIN-Win64-Shipping', 'VOIN' -ErrorAction SilentlyContinue) {
        throw 'Önce VOIN oyununu kendi menüsünden kapatın; ardından yeniden deneyin.'
    }
}

function Select-VoinFolder {
    Add-Type -AssemblyName System.Windows.Forms
    $picker = New-Object System.Windows.Forms.FolderBrowserDialog
    $picker.Description = 'Steam > VOIN > Yönet > Yerel dosyalara göz at ile açılan VOIN klasörünü seçin.'
    $picker.ShowNewFolderButton = $false
    try {
        if ($picker.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { throw 'İşlem iptal edildi. Hiçbir oyun dosyası değiştirilmedi.' }
        return $picker.SelectedPath
    } finally { $picker.Dispose() }
}

function Get-VoinPakDirectory([string]$GamePath) {
    if ([string]::IsNullOrWhiteSpace($GamePath)) { $GamePath = Select-VoinFolder }
    if (-not (Test-Path -LiteralPath $GamePath -PathType Container)) { throw 'Seçilen klasör bulunamadı.' }
    $game = [IO.Path]::GetFullPath((Resolve-Path -LiteralPath $GamePath).Path)
    $candidate = Join-Path $game 'VOIN\Content\Paks'
    # Also accept the nested VOIN folder or the Paks folder selected in Explorer.
    if (-not (Test-Path -LiteralPath (Join-Path $candidate 'VOIN-Windows.pak') -PathType Leaf)) {
        $candidate = Join-Path $game 'Content\Paks'
    }
    if (-not (Test-Path -LiteralPath (Join-Path $candidate 'VOIN-Windows.pak') -PathType Leaf)) { $candidate = $game }
    if (-not (Test-Path -LiteralPath (Join-Path $candidate 'VOIN-Windows.pak') -PathType Leaf)) {
        throw 'VOIN oyun klasörü seçilmedi. Steam üzerinden Yerel dosyalara göz at ile açılan klasörü seçin.'
    }
    return [IO.Path]::GetFullPath((Resolve-Path -LiteralPath $candidate).Path)
}

function Get-VoinManifest {
    $m = Get-Content -LiteralPath (Join-Path $script:PackageRoot 'payload\manifest.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($m.Schema -ne 1 -or @($m.OutputFiles).Count -ne 3 -or @($m.Fonts).Count -ne 4) { throw 'Yama bildirimi geçersiz.' }
    foreach ($f in $m.OutputFiles) {
        if ($f.Name -notin $script:PatchNames -or $f.SHA256 -notmatch '^[A-Fa-f0-9]{64}$') { throw 'Yama dosyası bildirimi geçersiz.' }
    }
    if (@($m.OutputFiles.Name | Select-Object -Unique).Count -ne 3) { throw 'Yinelenen yama dosyası.' }
    foreach ($f in $m.Fonts) {
        if ($f.Name -notin $script:FontNames -or $f.Delta -ne ('payload/fonts/' + $f.Name + '.vtd')) { throw 'Yazı tipi bildirimi geçersiz.' }
    }
    if (@($m.Fonts.Name | Select-Object -Unique).Count -ne 4) { throw 'Yinelenen yazı tipi.' }
    return $m
}

function Assert-VoinHash([string]$Path, [string]$Expected, [string]$Label) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw ('Eksik dosya: ' + $Label) }
    if ((Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -ne $Expected) { throw ('Dosya doğrulaması başarısız: ' + $Label) }
}

function New-VoinTemp {
    $base = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
    $temp = Join-Path $base ('VOIN-TR-' + [Guid]::NewGuid().ToString('N'))
    [IO.Directory]::CreateDirectory($temp) | Out-Null
    return $temp
}

function Remove-VoinTemp([string]$Path) {
    # Only the fresh, uniquely named temporary folder is ever recursively removed.
    $base = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\') + '\'
    $full = [IO.Path]::GetFullPath($Path)
    if (-not $full.StartsWith($base, [StringComparison]::OrdinalIgnoreCase) -or [IO.Path]::GetFileName($full) -notmatch '^VOIN-TR-[a-f0-9]{32}$') {
        throw 'Geçici klasör güvenlik kontrolü başarısız.'
    }
    if (Test-Path -LiteralPath $full) { Remove-Item -LiteralPath $full -Recurse -Force }
}

function Invoke-VoinTool([string]$Tool, [string[]]$Arguments, [string]$Label) {
    $result = & $Tool @Arguments 2>&1
    if ($LASTEXITCODE -ne 0) { throw ($Label + ' başarısız. Kurulum tamamlanmadı; oyun dosyaları korunuyor.') }
}

function Write-VoinPak([string]$Stage, [string]$OutputPath, $Manifest) {
    # Only pak headers/index are distributed. All font payloads are reconstructed locally.
    $layout = Get-Content -LiteralPath (Join-Path $script:PackageRoot 'payload\pak-layout.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $allowed = @('VOIN/Content/Localization/Game/en-US/Game.locres')
    foreach ($font in $Manifest.Fonts) { $allowed += 'VOIN/Content/Interface/Fonts/' + $font.Name }
    if ($layout.Length -ne 935184 -or @($layout.Segments).Count -gt 20) { throw 'Paket yerleşimi geçersiz.' }
    $stream = [IO.File]::Open($OutputPath, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
    try {
        foreach ($segment in $layout.Segments) {
            if ($segment.Kind -ceq 'data') {
                $bytes = [Convert]::FromBase64String($segment.Base64)
            } elseif ($segment.Kind -ceq 'file' -and $segment.Path -cin $allowed) {
                $bytes = [IO.File]::ReadAllBytes((Join-Path $Stage $segment.Path))
            } else { throw 'Paket yerleşiminde geçersiz dosya.' }
            if ($stream.Length + $bytes.Length -gt $layout.Length) { throw 'Paket boyutu sınırı aşıldı.' }
            $stream.Write($bytes, 0, $bytes.Length)
        }
        if ($stream.Length -ne $layout.Length) { throw 'Paket boyutu doğrulanamadı.' }
    } finally { $stream.Dispose() }
    Assert-VoinHash $OutputPath $layout.SHA256 'Türkçe paket'
}

function Build-VoinPackage([string]$PakDirectory, [string]$OutputDirectory, $Manifest) {
    $sourcePak = Join-Path $PakDirectory 'VOIN-Windows.pak'
    Assert-VoinHash $sourcePak $Manifest.OriginalPakSHA256 'VOIN sürümü (0.5.0.61 gerekli)'
    foreach ($file in $Manifest.PayloadFiles) {
        if ($file.Path -cnotmatch '^payload/(Game\.locres|pak-layout\.json|fonts/[A-Za-z-]+\.ufont\.vtd|iostore/VOIN-Windows_99_TR_P\.(utoc|ucas))$') { throw 'Paket içinde beklenmeyen dosya yolu.' }
        Assert-VoinHash (Join-Path $script:PackageRoot $file.Path) $file.SHA256 $file.Path
    }
    $extractor = Join-Path $script:PackageRoot 'tools\ExtractFonts.exe'
    Assert-VoinHash $extractor $Manifest.ExtractorSHA256 'ExtractFonts.exe'
    if (-not ('VoinFontDelta' -as [type])) { Add-Type -Path (Join-Path $PSScriptRoot 'Delta.cs') }
    $temp = New-VoinTemp
    try {
        $original = Join-Path $temp 'original'
        $stage = Join-Path $temp 'stage'
        [IO.Directory]::CreateDirectory($original) | Out-Null
        $fontDirectory = Join-Path $stage 'VOIN\Content\Interface\Fonts'
        $textDirectory = Join-Path $stage 'VOIN\Content\Localization\Game\en-US'
        [IO.Directory]::CreateDirectory($fontDirectory) | Out-Null
        [IO.Directory]::CreateDirectory($textDirectory) | Out-Null
        Write-Host 'Türkçe harfler, oyunun kendi yazı tipleriyle hazırlanıyor...'
        Invoke-VoinTool $extractor @($sourcePak, $original) 'Yazı tipi okuma'
        foreach ($font in $Manifest.Fonts) {
            $fontSource = Join-Path $original ('VOIN\Content\Interface\Fonts\' + $font.Name)
            Assert-VoinHash $fontSource $font.SourceSHA256 $font.Name
            [VoinFontDelta]::Apply($fontSource, (Join-Path $script:PackageRoot $font.Delta), (Join-Path $fontDirectory $font.Name))
            Assert-VoinHash (Join-Path $fontDirectory $font.Name) $font.TargetSHA256 $font.Name
        }
        Copy-Item -LiteralPath (Join-Path $script:PackageRoot 'payload\Game.locres') -Destination (Join-Path $textDirectory 'Game.locres')
        [IO.Directory]::CreateDirectory($OutputDirectory) | Out-Null
        Write-VoinPak $stage (Join-Path $OutputDirectory 'VOIN-Windows_99_TR_P.pak') $Manifest
        foreach ($extension in @('utoc', 'ucas')) {
            $name = 'VOIN-Windows_99_TR_P.' + $extension
            Copy-Item -LiteralPath (Join-Path $script:PackageRoot ('payload\iostore\' + $name)) -Destination (Join-Path $OutputDirectory $name)
        }
        foreach ($file in $Manifest.OutputFiles) { Assert-VoinHash (Join-Path $OutputDirectory $file.Name) $file.SHA256 $file.Name }
    } finally { Remove-VoinTemp $temp }
}

function Install-VoinTransaction([string]$SourceDirectory, [string]$PakDirectory, $Manifest) {
    $moved = New-Object 'System.Collections.Generic.List[string]'
    $pending = New-Object 'System.Collections.Generic.List[string]'
    try {
        foreach ($file in $Manifest.OutputFiles) {
            $target = Join-Path $PakDirectory $file.Name
            if (Test-Path -LiteralPath $target) { throw ('Mevcut dosya korunuyor: ' + $file.Name) }
            $staged = Join-Path $PakDirectory ($file.Name + '.install-' + [Guid]::NewGuid().ToString('N'))
            Copy-Item -LiteralPath (Join-Path $SourceDirectory $file.Name) -Destination $staged
            $pending.Add($staged)
            Assert-VoinHash $staged $file.SHA256 $file.Name
        }
        Assert-VoinClosed
        # Mountable .pak is moved last, after both IoStore companions.
        foreach ($file in @($Manifest.OutputFiles | Sort-Object @{Expression={if ($_.Name.EndsWith('.pak')) { 1 } else { 0 }}})) {
            $index = [Array]::IndexOf([object[]]@($Manifest.OutputFiles.Name), [object]$file.Name)
            $target = Join-Path $PakDirectory $file.Name
            Move-Item -LiteralPath $pending[$index] -Destination $target
            $moved.Add($target)
        }
        foreach ($file in $Manifest.OutputFiles) { Assert-VoinHash (Join-Path $PakDirectory $file.Name) $file.SHA256 $file.Name }
    } catch {
        foreach ($path in $moved) { if (Test-Path -LiteralPath $path -PathType Leaf) { Remove-Item -LiteralPath $path -Force } }
        throw
    } finally {
        foreach ($path in $pending) { if (Test-Path -LiteralPath $path -PathType Leaf) { Remove-Item -LiteralPath $path -Force } }
    }
}

function Invoke-VoinPatch {
    [CmdletBinding()]
    param([ValidateSet('Install','Uninstall','Build')][string]$Mode = 'Install', [string]$GamePath, [string]$OutputPath)
    if ($Mode -ne 'Build') { Assert-VoinClosed }
    $pak = Get-VoinPakDirectory $GamePath
    $manifest = Get-VoinManifest
    if ($Mode -eq 'Uninstall') {
        $existing = @($manifest.OutputFiles | Where-Object { Test-Path -LiteralPath (Join-Path $pak $_.Name) -PathType Leaf })
        if ($existing.Count -eq 0) { Write-Host 'Türkçe yama zaten kaldırılmış.'; return }
        foreach ($file in $existing) { Assert-VoinHash (Join-Path $pak $file.Name) $file.SHA256 $file.Name }
        $temp = New-VoinTemp
        $removed = New-Object 'System.Collections.Generic.List[object]'
        try {
            foreach ($file in $existing) {
                Copy-Item -LiteralPath (Join-Path $pak $file.Name) -Destination (Join-Path $temp $file.Name)
                Assert-VoinHash (Join-Path $temp $file.Name) $file.SHA256 $file.Name
            }
            Assert-VoinClosed
            foreach ($file in $existing) {
                Remove-Item -LiteralPath (Join-Path $pak $file.Name)
                $removed.Add($file)
            }
        } catch {
            foreach ($file in $removed) {
                $target = Join-Path $pak $file.Name
                if (-not (Test-Path -LiteralPath $target)) { Copy-Item -LiteralPath (Join-Path $temp $file.Name) -Destination $target }
            }
            throw
        } finally { Remove-VoinTemp $temp }
        Write-Host 'Türkçe yama kaldırıldı. Orijinal dosyalar ve kayıtlar değiştirilmedi.'
        return
    }
    if ($Mode -eq 'Install') {
        Assert-VoinHash (Join-Path $pak 'VOIN-Windows.pak') $manifest.OriginalPakSHA256 'VOIN sürümü (0.5.0.61 gerekli)'
        $existing = @($manifest.OutputFiles | Where-Object { Test-Path -LiteralPath (Join-Path $pak $_.Name) })
        foreach ($file in $existing) { Assert-VoinHash (Join-Path $pak $file.Name) $file.SHA256 $file.Name }
        if ($existing.Count -eq 3) { Write-Host 'Bu Türkçe yama zaten kurulu ve dosyaları doğrulandı.'; return }
        if ($existing.Count -gt 0) { throw 'Eksik bir yama kurulumu bulundu. Önce Kaldir.cmd ile kaldırıp tekrar kurun.' }
    }
    $temp = New-VoinTemp
    try {
        $built = Join-Path $temp 'built'
        Build-VoinPackage $pak $built $manifest
        if ($Mode -eq 'Build') {
            if ([string]::IsNullOrWhiteSpace($OutputPath)) { throw 'Build işlemi için OutputPath gerekli.' }
            $out = [IO.Path]::GetFullPath($OutputPath)
            if (Test-Path -LiteralPath $out) { throw 'Çıktı klasörü zaten var; mevcut dosyalar korunuyor.' }
            [IO.Directory]::CreateDirectory($out) | Out-Null
            foreach ($file in $manifest.OutputFiles) { Copy-Item -LiteralPath (Join-Path $built $file.Name) -Destination (Join-Path $out $file.Name) }
            Write-Host 'Üç dosyalı Türkçe paket hazırlandı. Oyuna kurulmadı.'
        } else {
            Install-VoinTransaction $built $pak $manifest
            Write-Host ''
            Write-Host 'Kurulum tamamlandı. VOIN oyununu Steam üzerinden açabilirsiniz.' -ForegroundColor Green
            Write-Host 'Dil seçiminde İngilizce (Birleşik Krallık bayrağı) seçili olmalı.'
            Write-Host 'Orijinal oyun dosyaları ve karakter kayıtları değiştirilmedi.'
        }
    } finally { Remove-VoinTemp $temp }
}
