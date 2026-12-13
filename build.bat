@echo off
setlocal
REM Set IRVINE to the folder containing Irvine32.inc and Irvine32.lib.
if "%IRVINE%"=="" set IRVINE=C:\Irvine
cd /d "%~dp0"
echo Building ParkPulse (32-bit MASM)...
ml /nologo /c /coff /I "%IRVINE%" /I asm /Fo asm\main.obj asm\main.asm
if errorlevel 1 goto fail
ml /nologo /c /coff /I "%IRVINE%" /I asm /Fo asm\file_io.obj asm\file_io.asm
if errorlevel 1 goto fail
ml /nologo /c /coff /I "%IRVINE%" /I asm /Fo asm\parking_core.obj asm\parking_core.asm
if errorlevel 1 goto fail
ml /nologo /c /coff /I "%IRVINE%" /I asm /Fo asm\search_sort.obj asm\search_sort.asm
if errorlevel 1 goto fail
ml /nologo /c /coff /I "%IRVINE%" /I asm /Fo asm\io_pipe.obj asm\io_pipe.asm
if errorlevel 1 goto fail
link /nologo /SUBSYSTEM:CONSOLE /MACHINE:X86 /OUT:asm\parking.exe asm\main.obj asm\file_io.obj asm\parking_core.obj asm\search_sort.obj asm\io_pipe.obj "%IRVINE%\Irvine32.lib" kernel32.lib user32.lib
if errorlevel 1 goto fail
echo Build complete: asm\parking.exe
goto end
:fail
echo BUILD FAILED. Check the MASM/Irvine include and library paths and compiler output.
exit /b 1
:end
endlocal
