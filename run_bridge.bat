@echo off
cd /d "%~dp0artifacts"
where xsct >nul 2>nul || call "D:\Xilinx\Vitis\2023.2\settings64.bat"
call xsct run_bridge.tcl
pause
