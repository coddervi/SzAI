@echo off
setlocal
cd /d "%~dp0"
if not exist .venv\Scripts\python.exe (
  py -3.11 -m venv .venv
  call .venv\Scripts\activate.bat
  python -m pip install --upgrade pip
  pip install -r requirements.txt
) else (
  call .venv\Scripts\activate.bat
)
python train.py --dataset data\train.jsonl --output outputs\szcore-0.1 --epochs 3
if errorlevel 1 (
  echo Training failed. Read the error above.
  exit /b 1
)
echo Training finished. Adapter is in outputs\szcore-0.1
