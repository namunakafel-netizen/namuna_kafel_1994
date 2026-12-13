# Namuna Kafel: serverni (agar ishlamayotgan bo'lsa) va ilovani ishga tushiradi.
# Ish stolidagi "Namuna Kafel" yorlig'i shu faylni chaqiradi.

$root = $PSScriptRoot
$exe = Join-Path ([Environment]::GetFolderPath('Desktop')) 'NAMUNA_KAFEL\Namuna_Kafel_Windows\namuna_kafel.exe'

function Test-KafelServer {
    try { Invoke-RestMethod 'http://127.0.0.1:8001/' -TimeoutSec 2 | Out-Null; return $true } catch { return $false }
}

if (-not (Test-KafelServer)) {
    Start-Process -FilePath (Join-Path $root 'Kafel_server.bat') -WorkingDirectory $root -WindowStyle Minimized
    foreach ($i in 1..40) {
        Start-Sleep -Milliseconds 1500
        if (Test-KafelServer) { break }
    }
}

Start-Process -FilePath $exe -WorkingDirectory (Split-Path $exe -Parent)
