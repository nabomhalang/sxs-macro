@echo off
type nul > "%~dp0STOP"
echo stop requested
timeout /t 2 > nul
