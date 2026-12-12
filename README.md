# Namuna Kafel ERP

Kafel va keramogranit savdosi uchun ERP (Flutter ilova + FastAPI server).
NTJ (stonex_erp) loyihasidan ajratilgan alohida nusxa: o'z serveri va bazasi bilan ishlaydi.

## Ishga tushirish (sinov)
    cd app
    flutter pub get
    flutter run -d windows

## Yig'ish
    cd app
    powershell -ExecutionPolicy Bypass -File build_kafel.ps1 -ApiUrl https://<kafel-server>.onrender.com

## Tuzilma
- app/      — Flutter ilova (Windows, Android, Web)
- backend/  — FastAPI server (Render)
- public/   — Web versiya (Vercel)
