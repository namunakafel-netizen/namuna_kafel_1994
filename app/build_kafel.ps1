# "Namuna Kafel" ilovasini yig'ish (NTJ bilan bitta kod, alohida server va baza).
#
# Ishlatish (app papkasida):
#   powershell -ExecutionPolicy Bypass -File build_kafel.ps1 -ApiUrl https://namuna-kafel.onrender.com
#   powershell -ExecutionPolicy Bypass -File build_kafel.ps1 -ApiUrl ... -Targets windows,apk
#
# Natijalar: Desktop\NAMUNA_KAFEL (Windows papkasi, APK) va ..\public_kafel (Web, Vercel uchun).
# Windows fayllari yig'ish vaqtida vaqtincha o'zgartiriladi va oxirida asl holiga qaytariladi.

param(
    [Parameter(Mandatory = $true)][string]$ApiUrl,
    [string[]]$Targets = @('windows', 'apk', 'web')
)

$ErrorActionPreference = 'Stop'
# -File orqali 'windows,apk' bitta matn bo'lib keladi
$Targets = @($Targets | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ })
$app = $PSScriptRoot
$repo = Split-Path $app -Parent
$brand = Join-Path $app 'branding\kafel'
$outRoot = Join-Path ([Environment]::GetFolderPath('Desktop')) 'NAMUNA_KAFEL'
$defines = @('--dart-define=BRAND=kafel', "--dart-define=API_URL=$ApiUrl")
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Update-TextFile([string]$path, [hashtable]$map) {
    $text = [IO.File]::ReadAllText($path, $utf8)
    foreach ($k in $map.Keys) {
        if (-not $text.Contains($k)) { throw "Topilmadi: '$k' ($path)" }
        $text = $text.Replace($k, $map[$k])
    }
    [IO.File]::WriteAllText($path, $text, $utf8)
}

function Invoke-Flutter([string[]]$argv) {
    & flutter @argv
    if ($LASTEXITCODE -ne 0) { throw "flutter $($argv -join ' ') xato bilan tugadi" }
}

New-Item -ItemType Directory -Force $outRoot | Out-Null
Push-Location $app
try {
    if ($Targets -contains 'windows') {
        # BINARY_NAME o'zgartirilmaydi (CMake keshi buziladi): exe nusxada qayta nomlanadi
        $files = @(
            'windows\runner\Runner.rc',
            'windows\runner\main.cpp',
            'windows\runner\resources\app_icon.ico'
        )
        $backup = Join-Path $env:TEMP ('kafel_win_backup_' + [Guid]::NewGuid())
        New-Item -ItemType Directory $backup | Out-Null
        foreach ($f in $files) { Copy-Item $f (Join-Path $backup ($f -replace '\\', '_')) }
        try {
            Update-TextFile (Join-Path $app 'windows\runner\Runner.rc') @{
                '"FileDescription", "stonex_erp"'    = '"FileDescription", "Namuna Kafel"'
                '"InternalName", "stonex_erp"'       = '"InternalName", "namuna_kafel"'
                '"OriginalFilename", "stonex_erp.exe"' = '"OriginalFilename", "namuna_kafel.exe"'
                '"ProductName", "stonex_erp"'        = '"ProductName", "Namuna Kafel"'
            }
            Update-TextFile (Join-Path $app 'windows\runner\main.cpp') @{
                'L"Stonex ERP — Namuna Tosh Jilo"' = 'L"Namuna Kafel"'
            }
            Copy-Item (Join-Path $brand 'app_icon.ico') 'windows\runner\resources\app_icon.ico' -Force

            Invoke-Flutter (@('build', 'windows', '--release') + $defines)
        }
        finally {
            foreach ($f in $files) { Copy-Item (Join-Path $backup ($f -replace '\\', '_')) $f -Force }
            Remove-Item $backup -Recurse -Force
        }
        $winOut = Join-Path $outRoot 'Namuna_Kafel_Windows'
        robocopy 'build\windows\x64\runner\Release' $winOut /MIR /XF namuna_kafel.exe /NFL /NDL /NJH /NJS | Out-Null
        if ($LASTEXITCODE -ge 8) { throw "robocopy xato: $LASTEXITCODE" }
        Move-Item (Join-Path $winOut 'stonex_erp.exe') (Join-Path $winOut 'namuna_kafel.exe') -Force
        Write-Host "Windows: $winOut\namuna_kafel.exe"
    }

    if ($Targets -contains 'apk') {
        Invoke-Flutter (@('build', 'apk', '--release') + $defines)
        Copy-Item 'build\app\outputs\flutter-apk\app-release.apk' (Join-Path $outRoot 'Namuna_Kafel.apk') -Force
        Write-Host "Android: $outRoot\Namuna_Kafel.apk"
    }

    if ($Targets -contains 'web') {
        Invoke-Flutter (@('build', 'web', '--release', '--output', 'build\web_kafel') + $defines)
        $webOut = Join-Path $repo 'public_kafel'
        robocopy 'build\web_kafel' $webOut /MIR /NFL /NDL /NJH /NJS | Out-Null
        if ($LASTEXITCODE -ge 8) { throw "robocopy xato: $LASTEXITCODE" }
        Copy-Item (Join-Path $brand 'web\favicon.png') $webOut -Force
        Copy-Item (Join-Path $brand 'web\icons\*') (Join-Path $webOut 'icons') -Force
        Update-TextFile (Join-Path $webOut 'index.html') @{
            '<title>Namuna Tosh Jilo — Stonex ERP</title>' = '<title>Namuna Kafel</title>'
            'content="NTJ ERP"'                           = 'content="Namuna Kafel"'
            'content="Namuna Tosh Jilo (NTJ) — Tabiiy tosh, marmar, granit va plitka korxonasi ERP boshqaruv tizimi."' = 'content="Namuna Kafel — kafel va keramogranit savdosi uchun ERP boshqaruv tizimi."'
        }
        $manifest = Join-Path $webOut 'manifest.json'
        $m = [IO.File]::ReadAllText($manifest, $utf8)
        $m = $m -replace '"name":\s*"[^"]*"', '"name": "Namuna Kafel"'
        $m = $m -replace '"short_name":\s*"[^"]*"', '"short_name": "Namuna Kafel"'
        $m = $m -replace '"background_color":\s*"[^"]*"', '"background_color": "#0B1F2A"'
        $m = $m -replace '"theme_color":\s*"[^"]*"', '"theme_color": "#0B1F2A"'
        $m = $m -replace '"description":\s*"[^"]*"', '"description": "Namuna Kafel ERP"'
        [IO.File]::WriteAllText($manifest, $m, $utf8)
        Write-Host "Web: $webOut"
    }
}
finally {
    Pop-Location
}
