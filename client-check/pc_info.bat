@echo off
chcp 65001 > nul
setlocal EnableDelayedExpansion

REM ============================================================================
REM Тема: Диагностика и аудит клиентского компьютера (Часть 2)
REM Выполнил: Хачатрян Н.Э.
REM Дата: 01.12.2026
REM ============================================================================

set "REPORT=%~dp0pc_report.txt"
set "TEMP_APPS=%TEMP%\apps_list.txt"

REM Очистка старого отчета перед запуском
if exist "%REPORT%" del /f /q "%REPORT%"
if exist "%TEMP_APPS%" del /f /q "%TEMP_APPS%"

call :log "=========================================================="
call :log "ОТЧЕТ ПО ДИАГНОСТИКЕ И АУДИТУ РАБОЧЕГО МЕСТА"
call :log "=========================================================="
call :log ""

REM --- БЛОК 1. ОПЕРАЦИОННАЯ СИСТЕМА ---
call :log "[1. Операционная система]"
set "OS_NAME="
set "OS_VER="
for /f "usebackq delims=" %%a in (`powershell -NoProfile -Command "(Get-CimInstance Win32_OperatingSystem).Caption" 2^>nul`) do set "OS_NAME=%%a"
for /f "usebackq delims=" %%a in (`powershell -NoProfile -Command "(Get-CimInstance Win32_OperatingSystem).Version" 2^>nul`) do set "OS_VER=%%a"

if defined OS_NAME (
    call :log "Система: !OS_NAME!"
) else (
    call :log "Система: Не удалось получить данные об ОС"
)
if defined OS_VER (
    call :log "Версия: !OS_VER!"
) else (
    call :log "Версия: Не удалось получить версию ОС"
)
call :log ""

REM --- БЛОК 2. ПРОЦЕССОР ---
call :log "[2. Процессор]"
set "CPU_NAME="
for /f "usebackq delims=" %%a in (`powershell -NoProfile -Command "(Get-CimInstance Win32_Processor | Select-Object -First 1).Name" 2^>nul`) do set "CPU_NAME=%%a"

if defined CPU_NAME (
    call :log "Модель: !CPU_NAME!"
) else (
    call :log "Модель: Не удалось получить данные о процессоре"
)
call :log ""

REM --- БЛОК 3. ОПЕРАТИВНАЯ ПАМЯТЬ ---
call :log "[3. Оперативная память]"
set "RAM_TOTAL="
set "RAM_FREE="
for /f "usebackq delims=" %%a in (`powershell -NoProfile -Command "[math]::Round((Get-CimInstance Win32_OperatingSystem).TotalVisibleMemorySize / 1MB, 1)" 2^>nul`) do set "RAM_TOTAL=%%a"
for /f "usebackq delims=" %%a in (`powershell -NoProfile -Command "[math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 1)" 2^>nul`) do set "RAM_FREE=%%a"

if defined RAM_TOTAL (
    call :log "Всего памяти: !RAM_TOTAL! ГБ"
) else (
    call :log "Всего памяти: Не удалось получить данные"
)
if defined RAM_FREE (
    call :log "Свободно памяти: !RAM_FREE! ГБ"
) else (
    call :log "Свободно памяти: Не удалось получить данные"
)
call :log ""

REM --- БЛОК 4. ДИСК C ---
call :log "[4. Диск C:]"
set "DISK_TOTAL="
set "DISK_FREE="
for /f "usebackq delims=" %%a in (`powershell -NoProfile -Command "[math]::Round((Get-CimInstance Win32_LogicalDisk -Filter \"DeviceID='C:'\").Size / 1GB, 1)" 2^>nul`) do set "DISK_TOTAL=%%a"
for /f "usebackq delims=" %%a in (`powershell -NoProfile -Command "[math]::Round((Get-CimInstance Win32_LogicalDisk -Filter \"DeviceID='C:'\").FreeSpace / 1GB, 1)" 2^>nul`) do set "DISK_FREE=%%a"

if defined DISK_TOTAL (
    call :log "Общий размер: !DISK_TOTAL! ГБ"
) else (
    call :log "Общий размер: Не удалось получить данные о диске"
)
if defined DISK_FREE (
    call :log "Свободно места: !DISK_FREE! ГБ"
) else (
    call :log "Свободно места: Не удалось получить данные о свободном месте"
)
call :log ""

REM --- БЛОК 5. СБОР И ОЧИСТКА СПИСКА ПРОГРАММ ---
call :log "=========================================================="
call :log "[5. Установленные программы]"
call :log "=========================================================="

set "RAW_APPS=%TEMP%\raw_apps.txt"
if exist "%RAW_APPS%" del /f /q "%RAW_APPS%"

for /f "tokens=2*" %%a in ('reg query "HKLM\Software\Microsoft\Windows\CurrentVersion\Uninstall" /s /v DisplayName 2^>nul ^| findstr /i "DisplayName"') do (
    echo %%b>> "%RAW_APPS%"
)
for /f "tokens=2*" %%a in ('reg query "HKLM\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall" /s /v DisplayName 2^>nul ^| findstr /i "DisplayName"') do (
    echo %%b>> "%RAW_APPS%"
)

REM Сортировка и удаление дубликатов через PowerShell
if exist "%RAW_APPS%" (
    powershell -NoProfile -Command "Get-Content '%RAW_APPS%' -Encoding Default | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' } | Sort-Object -Unique | Set-Content '%TEMP_APPS%' -Encoding UTF8"
    del /f /q "%RAW_APPS%"
)

if exist "%TEMP_APPS%" (
    for /f "usebackq delims=" %%a in ("%TEMP_APPS%") do (
        call :log " - %%a"
    )
) else (
    call :log "Не удалось получить список установленных программ."
)
call :log ""

REM --- БЛОК 6. АУДИТ БАЗОВОГО ОФИСНОГО ПО ---
call :log "=========================================================="
call :log "[6. Проверка базового офисного ПО]"
call :log "=========================================================="
call :log "Эталонный набор: Офисный пакет, Браузер, PDF-ридер, Архиватор, Антивирус."
call :log ""

REM 1) Офисный пакет
set "FOUND_OFFICE="
for /f "usebackq delims=" %%a in (`findstr /i "Office LibreOffice OpenOffice МойОфис" "%TEMP_APPS%" 2^>nul`) do (
    if not defined FOUND_OFFICE set "FOUND_OFFICE=%%a"
)
if defined FOUND_OFFICE (
    call :log "[OK] Офисный пакет: найдено (!FOUND_OFFICE!)."
) else (
    call :log "[!] Не обнаружен офисный пакет. Для работы с документами и таблицами рекомендуется установить LibreOffice или МойОфис."
)

REM 2) Браузер
set "FOUND_BROWSER="
for /f "usebackq delims=" %%a in (`findstr /i "Chrome Firefox Яндекс Yandex" "%TEMP_APPS%" 2^>nul`) do (
    if not defined FOUND_BROWSER set "FOUND_BROWSER=%%a"
)
if defined FOUND_BROWSER (
    call :log "[OK] Веб-браузер: установлен сторонний браузер (!FOUND_BROWSER!)."
) else (
    findstr /i "Edge" "%TEMP_APPS%" >nul 2>&1
    if !errorlevel! equ 0 (
        call :log "[ИНФО] Веб-браузер: обнаружен только Microsoft Edge (является встроенным компонентом системы, требует проверки настроек)."
    ) else (
        call :log "[!] Не обнаружен современный веб-браузер. Рекомендуется установить Яндекс.Браузер или Google Chrome."
    )
)

REM 3) Программа для чтения PDF
set "FOUND_PDF="
for /f "usebackq delims=" %%a in (`findstr /i "Acrobat Foxit SumatraPDF PDF" "%TEMP_APPS%" 2^>nul`) do (
    if not defined FOUND_PDF set "FOUND_PDF=%%a"
)
if defined FOUND_PDF (
    call :log "[OK] Просмотр PDF: найдено (!FOUND_PDF!)."
) else (
    call :log "[!] Не обнаружена специализированная программа для PDF. Для корректной печати документов рекомендуется установить SumatraPDF или Foxit Reader."
)

REM 4) Архиватор
set "FOUND_ARCH="
for /f "usebackq delims=" %%a in (`findstr /i "7-Zip WinRAR WinZip PeaZip" "%TEMP_APPS%" 2^>nul`) do (
    if not defined FOUND_ARCH set "FOUND_ARCH=%%a"
)
if defined FOUND_ARCH (
    call :log "[OK] Архиватор: найдено (!FOUND_ARCH!)."
) else (
    call :log "[!] Не обнаружен архиватор. Для работы с вложениями в почте рекомендуется установить 7-Zip или WinRAR."
)

REM 5) Антивирус
set "FOUND_AV="
for /f "usebackq delims=" %%a in (`findstr /i "Kaspersky ESET Dr.Web Avast AVG Defender" "%TEMP_APPS%" 2^>nul`) do (
    if not defined FOUND_AV set "FOUND_AV=%%a"
)
if defined FOUND_AV (
    call :log "[OK] Антивирусная защита: найдено (!FOUND_AV!)."
) else (
    call :log "[ИНФО] Антивирусная защита: сторонний антивирус не найден (используется встроенный Microsoft Defender)."
)
call :log ""

REM --- БЛОК 7. ПОИСК НЕЦЕЛЕВОГО (ИЗЛИШНЕГО) ПО ---
call :log "=========================================================="
call :log "[7. Рекомендации по проверке нецелевого ПО]"
call :log "=========================================================="

REM Группа 1: Игровое ПО
call :log "1. Игровые платформы и игры:"
set "HAS_GAMES=0"
for /f "usebackq delims=" %%a in (`findstr /i "Steam Epic GOG Origin Ubisoft Battle.net Riot Game Gaming" "%TEMP_APPS%" 2^>nul`) do (
    call :log "   - [ПРОВЕРИТЬ] %%a (не относится к базовым офисным задачам и подлежит проверке)"
    set "HAS_GAMES=1"
)
if "!HAS_GAMES!"=="0" call :log "   - Не обнаружено."

REM Группа 2: Торрент-клиенты
call :log "2. Торрент-клиенты и P2P-сети:"
set "HAS_TORRENT=0"
for /f "usebackq delims=" %%a in (`findstr /i "torrent uTorrent BitTorrent qBittorrent Vuze Zona MediaGet" "%TEMP_APPS%" 2^>nul`) do (
    call :log "   - [ПРОВЕРИТЬ] %%a (создает нагрузку на сеть и риски безопасности, подлежит проверке)"
    set "HAS_TORRENT=1"
)
if "!HAS_TORRENT!"=="0" call :log "   - Не обнаружено."

REM Группа 3: Мессенджеры
call :log "3. Мессенджеры и средства общения:"
set "HAS_MESS=0"
for /f "usebackq delims=" %%a in (`findstr /i "Discord Telegram WhatsApp Viber Skype" "%TEMP_APPS%" 2^>nul`) do (
    call :log "   - [ПРОВЕРИТЬ] %%a (не входит в базовый офисный пакет; уточнить, используется ли для рабочих задач)"
    set "HAS_MESS=1"
)
if "!HAS_MESS!"=="0" call :log "   - Не обнаружено."

REM Группа 4: Развлекательное ПО и медиасервисы
call :log "4. Медиа- и развлекательные приложения:"
set "HAS_MEDIA=0"
for /f "usebackq delims=" %%a in (`findstr /i "Spotify iTunes Twitch Netflix" "%TEMP_APPS%" 2^>nul`) do (
    call :log "   - [ПРОВЕРИТЬ] %%a (не относится к базовым офисным задачам и подлежит проверке)"
    set "HAS_MEDIA=1"
)
if "!HAS_MEDIA!"=="0" call :log "   - Не обнаружено."

REM Удаление временного файла
if exist "%TEMP_APPS%" del /f /q "%TEMP_APPS%"

call :log ""
call :log "=========================================================="
call :log "Аудит завершен. Полный отчет сохранен в: pc_report.txt"
call :log "=========================================================="
pause
exit /b

REM ============================================================================
REM ПОДПРОГРАММА ВЫВОДА В КОНСОЛЬ И В ФАЙЛ
REM ============================================================================
:log
if "%~1"=="" (
    echo(
    echo(>> "%REPORT%"
) else (
    echo(%~1
    echo(%~1>> "%REPORT%"
)
exit /b
