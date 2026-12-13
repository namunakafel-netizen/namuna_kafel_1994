# Namuna Kafel — mijozga tarqatiladigan 2 faylni yangilaydi:
#   Ish stoli\Namuna Kafel\Kompyuter uchun\Namuna_Kafel_Setup.exe  (noutbuk uchun bitta o'rnatuvchi)
#   Ish stoli\Namuna Kafel\Telefon uchun\Namuna_Kafel.apk          (telefon uchun)
# Ikkalasi ham Render serveriga (https://namuna-kafel.onrender.com) ulanadi.
# Kodda har qanday o'zgarishdan keyin shu skriptni ishga tushiring:
#   powershell -ExecutionPolicy Bypass -File Tarqatish_tayyorla.ps1

$ErrorActionPreference = 'Stop'
$root   = $PSScriptRoot
$app    = Join-Path $root 'app'
$apiUrl = 'https://namuna-kafel.onrender.com'
$out    = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Namuna Kafel'
$iscc   = @("$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe",
            "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
            "$env:ProgramFiles\Inno Setup 6\ISCC.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $iscc) { throw 'Inno Setup 6 topilmadi (ISCC.exe)' }

$ver = ((Select-String -Path (Join-Path $app 'pubspec.yaml') -Pattern '^version:\s*(\S+)').Matches[0].Groups[1].Value) -replace '\+.*$', ''
$outPc    = Join-Path $out 'Kompyuter uchun'
$outPhone = Join-Path $out 'Telefon uchun'
New-Item -ItemType Directory -Force $outPc, $outPhone | Out-Null
Write-Host "Versiya: $ver   Papka: $out" -ForegroundColor Cyan

function Invoke-Step($name, [scriptblock]$block) {
    Write-Host "`n=== $name ===" -ForegroundColor Yellow
    & $block
    if ($LASTEXITCODE -ne 0) { throw "$name muvaffaqiyatsiz (kod $LASTEXITCODE)" }
}

Push-Location $app
try {
    # 1) Windows build + Visual C++ kutubxonalari + o'rnatuvchi
    Invoke-Step 'Windows build' { flutter build windows --release "--dart-define=API_URL=$apiUrl" }
    $rel = Join-Path $app 'build\windows\x64\runner\Release'
    foreach ($dll in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') {
        Copy-Item (Join-Path $env:WINDIR "System32\$dll") $rel -Force
    }
    Invoke-Step 'O''rnatuvchi (setup.exe)' { & $iscc /Q "/DAppVer=$ver" "/DOutDir=$outPc" (Join-Path $root 'installer.iss') }

    # 2) APK. Kompyuterda xotira kam bo'lgani uchun Gradle vaqtincha tejamkor rejimda ishlaydi
    $gp = Join-Path $app 'android\gradle.properties'
    $orig = [IO.File]::ReadAllText($gp)
    try {
        $low = $orig -replace '-Xmx\d+G', '-Xmx2G' -replace 'MaxMetaspaceSize=\d+G', 'MaxMetaspaceSize=768m'
        $low += "`nkotlin.compiler.execution.strategy=in-process`norg.gradle.workers.max=2`norg.gradle.parallel=false`n"
        [IO.File]::WriteAllText($gp, $low)
        Invoke-Step 'APK build' { flutter build apk --release --target-platform android-arm,android-arm64 "--dart-define=API_URL=$apiUrl" }
    } finally {
        [IO.File]::WriteAllText($gp, $orig)   # sozlama har doim asl holiga qaytadi
    }
    Copy-Item (Join-Path $app 'build\app\outputs\flutter-apk\app-release.apk') (Join-Path $outPhone 'Namuna_Kafel.apk') -Force
} finally {
    Pop-Location
}

Write-Host "`nTAYYOR:" -ForegroundColor Green
Get-ChildItem $out -Recurse -File | Select-Object @{n='Papka'; e={$_.Directory.Name}}, Name, @{n='MB'; e={[math]::Round($_.Length / 1MB, 1)}}, LastWriteTime | Format-Table -AutoSize
