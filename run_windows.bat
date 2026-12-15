@echo off
cd /d "%~dp0"
if not exist .venv\Scripts\python.exe (
    python -m venv .venv || exit /b 1
)
.venv\Scripts\python.exe -m pip install -r requirements.txt || exit /b 1
echo Open http://127.0.0.1:8000 in your browser.
.venv\Scripts\python.exe app.py
