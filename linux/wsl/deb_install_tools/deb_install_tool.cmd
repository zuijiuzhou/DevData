@echo off
call powershell.exe  -ExecutionPolicy Bypass -File %~dp0\deb_install_tool.ps1 %*
pause