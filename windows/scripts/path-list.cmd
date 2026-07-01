@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0priv\path-list.ps1" --% %*
