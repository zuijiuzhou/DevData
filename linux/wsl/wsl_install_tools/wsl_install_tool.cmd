@echo off
call powershell.exe  -ExecutionPolicy Bypass -File %~dp0\wsl_install_tool.ps1 %*
@REM powershell -Command "Start-Process -Verb RunAs powershell -ExecutionPolicy Bypass '%~dp0\wsl_install_tool.ps1' %*"
@REM powershell -Command "Start-Process -Verb RunAs powershell -ArgumentList '-ExecutionPolicy Bypass -File ""%~dp0\wsl_install_tool.ps1"" %* '"

pause