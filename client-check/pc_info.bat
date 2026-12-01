@echo off
chcp 65001 > nul

REM Тема: Диагностика клиентского компьютера
REM Выполнил: Хачатрян Н.Э.
REM Дата: 01.12.2026

set "REPORT=%~dp0pc_report.txt"

echo ==========================================
echo Диагностика компьютера
echo ==========================================

echo ========================================== > "%REPORT%"
echo Диагностика компьютера >> "%REPORT%"
echo ========================================== >> "%REPORT%"

REM 1. Операционная система
echo.
echo [Операционная система]
echo. >> "%REPORT%"
echo [Операционная система] >> "%REPORT%"
for /f "tokens=2 delims==" %%a in ('wmic os get Caption /value ^| find "="') do set "OS_NAME=%%a"
for /f "tokens=2 delims==" %%a in ('wmic os get Version /value ^| find "="') do set "OS_VER=%%a"
echo Система: %OS_NAME%
echo Версия: %OS_VER%
echo Система: %OS_NAME% >> "%REPORT%"
echo Версия: %OS_VER% >> "%REPORT%"

REM 2. Процессор
echo.
echo [Процессор]
echo. >> "%REPORT%"
echo [Процессор] >> "%REPORT%"
for /f "tokens=2 delims==" %%a in ('wmic cpu get Name /value ^| find "="') do set "CPU_NAME=%%a"
echo Модель: %CPU_NAME%
echo Модель: %CPU_NAME% >> "%REPORT%"

REM 3. Оперативная память (перевод из КБ в ГБ)
echo.
echo [Оперативная память]
echo. >> "%REPORT%"
echo [Оперативная память] >> "%REPORT%"
for /f "tokens=2 delims==" %%a in ('wmic OS get TotalVisibleMemorySize /value ^| find "="') do set /a "RAM_TOTAL=%%a / 1048576"
for /f "tokens=2 delims==" %%a in ('wmic OS get FreePhysicalMemory /value ^| find "="') do set /a "RAM_FREE=%%a / 1048576"
echo Всего памяти: %RAM_TOTAL% ГБ
echo Свободно памяти: %RAM_FREE% ГБ
echo Всего памяти: %RAM_TOTAL% ГБ >> "%REPORT%"
echo Свободно памяти: %RAM_FREE% ГБ >> "%REPORT%"

REM 4. Диск C (перевод из байт в ГБ)
echo.
echo [Диск C]
echo. >> "%REPORT%"
echo [Диск C] >> "%REPORT%"
for /f "tokens=2 delims==" %%a in ('wmic logicaldisk where "DeviceID='C:'" get Size /value ^| find "="') do (
    set "DISK_TOTAL_B=%%a"
)
for /f "tokens=2 delims==" %%a in ('wmic logicaldisk where "DeviceID='C:'" get FreeSpace /value ^| find "="') do (
    set "DISK_FREE_B=%%a"
)
REM Отрезаем последние 6 знаков (делим на миллион), чтобы set /a не сломался от больших чисел, и делим на 1073
set /a "DISK_TOTAL=%DISK_TOTAL_B:~0,-6% / 1073"
set /a "DISK_FREE=%DISK_FREE_B:~0,-6% / 1073"
echo Общий размер: %DISK_TOTAL% ГБ
echo Свободно места: %DISK_FREE% ГБ
echo Общий размер: %DISK_TOTAL% ГБ >> "%REPORT%"
echo Свободно места: %DISK_FREE% ГБ >> "%REPORT%"

REM 5. Установленные программы (через реестр)
echo.
echo ==========================================
echo Установленные программы
echo ==========================================
echo. >> "%REPORT%"
echo ========================================== >> "%REPORT%"
echo Установленные программы >> "%REPORT%"
echo ========================================== >> "%REPORT%"

for /f "tokens=2*" %%a in ('reg query "HKLM\Software\Microsoft\Windows\CurrentVersion\Uninstall" /s /v DisplayName 2^>nul ^| findstr "DisplayName"') do (
    echo - %%b
    echo - %%b >> "%REPORT%"
)
for /f "tokens=2*" %%a in ('reg query "HKLM\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall" /s /v DisplayName 2^>nul ^| findstr "DisplayName"') do (
    echo - %%b
    echo - %%b >> "%REPORT%"
)

echo.
echo ==========================================
echo Отчёт сохранён в файл pc_report.txt
pause
