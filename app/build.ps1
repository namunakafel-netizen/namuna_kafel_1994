# Namuna Kafel ilovasini yig'ish.
#
# Ishlatish (app papkasida):
#   powershell -ExecutionPolicy Bypass -File build.ps1 -ApiUrl https://namuna-kafel.onrender.com
#   powershell -ExecutionPolicy Bypass -File build.ps1 -ApiUrl ... -Targets windows,apk
#
# Natijalar: Desktop\NAMUNA_KAFEL (Windows papkasi, APK) va ..\public (Web, Vercel uchun)

param(
    [Parameter(Mandatory = $true)][string]$ApiUrl,
    [string[]]$Targets = @('windows', 'apk', 'web')
)

$ErrorActionPreference = 'Stop'
$Targets = @($Targets | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ })
$app = $PSScriptRoot
$repo = Split-Path $app -Parent
$outRoot = Join-Path ([Environment]::GetFolderPath('Desktop')) 'NAMUNA_KAFEL'
$defines = @("--dart-define=API_URL=$ApiUrl")

function Invoke-Flutter([string[]]$argv) {
    & flutter @argv
    if ($LASTEXITCODE -ne 0) { throw "flutter $($argv -join ' ') xato bilan tugadi" }
}

New-Item -ItemType Directory -Force $outRoot | Out-Null
Push-Location $app
try {
    if ($Targets -contains 'windows') {
        Invoke-Flutter (@('build', 'windows', '--release') + $defines)
        $winOut = Join-Path $outRoot 'Namuna_Kafel_Windows'
        robocopy 'build\windows\x64\runner\Release' $winOut /MIR /NFL /NDL /NJH /NJS | Out-Null
        if ($LASTEXITCODE -ge 8) { throw "robocopy xato: $LASTEXITCODE" }
        Write-Host "Windows: $winOut\namuna_kafel.exe"
    }
    if ($Targets -contains 'apk') {
        Invoke-Flutter (@('build', 'apk', '--release') + $defines)
        Copy-Item 'build\app\outputs\flutter-apk\app-release.apk' (Join-Path $outRoot 'Namuna_Kafel.apk') -Force
        Write-Host "Android: $outRoot\Namuna_Kafel.apk"
    }
    if ($Targets -contains 'web') {
        Invoke-Flutter (@('build', 'web', '--release') + $defines)
        $webOut = Join-Path $repo 'public'
        robocopy 'build\web' $webOut /MIR /NFL /NDL /NJH /NJS | Out-Null
        if ($LASTEXITCODE -ge 8) { throw "robocopy xato: $LASTEXITCODE" }
        Write-Host "Web: $webOut"
    }
}
finally {
    Pop-Location
}
