@echo off
setlocal
cd /d "%~dp0"
godot --path "%~dp0" %*
