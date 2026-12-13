@echo off
chcp 65001 >nul
title Namuna Kafel - server
rem Namuna Kafel serverini shu kompyuterda ishga tushiradi (baza: backend\kafel_local.db).
rem Bu oyna ochiq turgancha ilova ishlaydi. Yopsangiz server to'xtaydi.
cd /d "%~dp0backend"
if not exist ".venv\Scripts\python.exe" (
  echo Birinchi ishga tushirish: kutubxonalar o'rnatilmoqda, biroz kuting...
  python -m venv .venv || goto :err
  ".venv\Scripts\python.exe" -m pip install -q -r requirements.txt || goto :err
)
if not exist ".env.local" (
  ".venv\Scripts\python.exe" scripts\local_password.py || goto :err
)
for /f "usebackq tokens=1,* delims==" %%a in (".env.local") do set "%%a=%%b"
set "DATABASE_URL=sqlite:///./kafel_local.db"
echo.
echo Namuna Kafel serveri ishlayapti: http://127.0.0.1:8001
echo Ilovaga kirish: login admin, parol - o'zingiz qo'ygan parol.
echo.
".venv\Scripts\python.exe" -m uvicorn app.main:app --host 127.0.0.1 --port 8001
goto :eof
:err
echo Xatolik yuz berdi.
pause
