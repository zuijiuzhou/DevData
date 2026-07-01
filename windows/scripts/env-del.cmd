@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0priv\env-del.ps1" --% %*
