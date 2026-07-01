@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0priv\env-add.ps1" --% %*
