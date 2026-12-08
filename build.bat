@echo off
cd /d "%~dp0"
where vivado >nul 2>nul
if errorlevel 1 (
  for %%D in (D C E F) do (
    if exist "%%D:\Xilinx\Vivado\2023.2\settings64.bat" (
      call "%%D:\Xilinx\Vivado\2023.2\settings64.bat"
      goto :found
    )
  )
  echo Khong tim thay Vivado 2023.2. Them thu muc bin cua Vivado vao PATH.
  pause
  exit /b 1
)
:found
vivado -mode batch -source build.tcl
pause