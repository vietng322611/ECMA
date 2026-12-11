@echo off
rem ECMA - seed demo data (Windows)
rem Usage: demo\seed.bat [--force] [--dry-run] [--file ^<path^>]
setlocal EnableDelayedExpansion
chcp 65001 >nul
cd /d "%~dp0.."

set "SQL_FILE=demo\seed-demo.sql"
set "DRY_RUN="
set "FORCE="

:parse
if "%~1"=="" goto parsed
if /i "%~1"=="--dry-run" (set "DRY_RUN=1" & shift & goto parse)
if /i "%~1"=="--force"    (set "FORCE=1" & shift & goto parse)
if /i "%~1"=="--file"     (set "SQL_FILE=%~2" & shift & shift & goto parse)
if /i "%~1"=="-f"         (set "SQL_FILE=%~2" & shift & shift & goto parse)
echo [ERROR] Unknown option: %~1
echo         Usage: demo\seed.bat [--force] [--dry-run] [--file ^<path^>]
exit /b 1

:parsed
if not exist "%SQL_FILE%" (
    echo [ERROR] SQL file not found: %SQL_FILE%
    exit /b 1
)

rem --- .env ---------------------------------------------------------------
set "ENV_FILE="
if exist ".env" set "ENV_FILE=%CD%\.env"
if not defined ENV_FILE (
    echo.
    echo [ERROR] No .env found in "%CD%".
    echo         Copy .env.example to .env and fill in the connection settings.
    echo.
    pause
    exit /b 1
)

set "DB_NAME="
set "DB_HOST="
set "DB_PORT="
set "DB_USER="
set "DB_PASS="
set "CONN_STRING="
set "SSL_MODE="

rem Environment variables win over .env only when .env leaves a key empty.
for /f "usebackq tokens=1* delims==" %%A in ("%ENV_FILE%") do call :read_env "%%A" "%%B"

rem ECMA_CONNECTION_STRING overrides the individual keys, as in the app.
if defined CONN_STRING call :parse_conn_string "%CONN_STRING%"

if not defined DB_NAME set "DB_NAME=%POSTGRES_DB%"
if not defined DB_USER set "DB_USER=%POSTGRES_USER%"
if not defined DB_PASS set "DB_PASS=%POSTGRES_PASSWORD%"
if not defined DB_HOST set "DB_HOST=%POSTGRES_HOST%"
if not defined DB_PORT set "DB_PORT=%POSTGRES_PORT%"

if not defined DB_NAME (
    echo.
    echo [ERROR] Cannot determine the database name.
    echo         Set ECMA_CONNECTION_STRING or POSTGRES_DB in .env.
    pause
    exit /b 1
)
if not defined DB_USER (
    echo.
    echo [ERROR] Cannot determine the database user.
    echo         Set ECMA_CONNECTION_STRING or POSTGRES_USER in .env.
    pause
    exit /b 1
)
if not defined DB_HOST set "DB_HOST=localhost"
if not defined DB_PORT set "DB_PORT=5432"

rem --- report -------------------------------------------------------------
echo.
echo SQL file : %SQL_FILE%
echo Database : !DB_NAME!
echo Server   : !DB_HOST!:!DB_PORT!
echo User     : !DB_USER!
echo Config   : !ENV_FILE!

echo !DB_NAME! | findstr /i /r "dev test demo" >nul
if errorlevel 1 (
    set "NAME_OK="
    echo Guard    : no dev / test / demo token in the database name
) else (
    set "NAME_OK=1"
    echo Guard    : database name accepted
)

if defined DRY_RUN (
    echo.
    if defined NAME_OK (
        echo --dry-run: would seed !DB_NAME!.
    ) else if defined FORCE (
        echo --dry-run: would seed !DB_NAME! because --force was given.
    ) else (
        echo --dry-run: would refuse without --force.
    )
    echo --dry-run: no connection opened, nothing written.
    exit /b 0
)

if not defined NAME_OK if not defined FORCE (
    echo.
    echo [REFUSED] "!DB_NAME!" does not look like a development database.
    echo           Re-run with --force if this is intentional.
    echo.
    pause
    exit /b 1
)

rem --- psql ---------------------------------------------------------------
set "PSQL="
for /f "delims=" %%P in ('where psql 2^>nul') do if not defined PSQL set "PSQL=%%P"
if not defined PSQL if exist "E:\PostgreSQL\bin\psql.exe" set "PSQL=E:\PostgreSQL\bin\psql.exe"
if not defined PSQL if exist "%ProgramFiles%\PostgreSQL\bin\psql.exe" set "PSQL=%ProgramFiles%\PostgreSQL\bin\psql.exe"
if not defined PSQL for /d %%D in ("%ProgramFiles%\PostgreSQL\*" "C:\PostgreSQL\*" "D:\PostgreSQL\*" "E:\PostgreSQL\*") do if not defined PSQL if exist "%%~fD\bin\psql.exe" set "PSQL=%%~fD\bin\psql.exe"
if not defined PSQL for /f "tokens=2,*" %%A in ('reg query "HKLM\SOFTWARE\PostgreSQL\Installations" /s 2^>nul ^| findstr /i "BaseDirectory"') do if not defined PSQL if exist "%%B\psql.exe" set "PSQL=%%B\psql.exe"

if not defined PSQL (
    echo.
    echo [ERROR] psql was not found.
    echo         Install the PostgreSQL client tools, or run it inside the container:
    echo           docker compose exec -T postgres psql -U !DB_USER! -d !DB_NAME! ^< %SQL_FILE%
    echo.
    pause
    exit /b 1
)

echo Client   : !PSQL!

set "PGPASSWORD=!DB_PASS!"
set "PGCLIENTENCODING=UTF8"
if defined SSL_MODE set "PGSSLMODE=!SSL_MODE!"
if defined FORCE set "PGOPTIONS=-c ecma.demo_seed_override=on"

echo.
echo Seeding...
echo.

"!PSQL!" -X -q -1 -v ON_ERROR_STOP=1 -h "!DB_HOST!" -p "!DB_PORT!" -U "!DB_USER!" -d "!DB_NAME!" -f "%SQL_FILE%"

set "EXITCODE=!ERRORLEVEL!"
set "PGPASSWORD="
set "PGOPTIONS="

echo.
if "!EXITCODE!"=="0" (
    echo Done.
) else (
    echo Failed with exit code !EXITCODE!. The transaction was rolled back.
)
echo.
pause
exit /b !EXITCODE!

rem ===========================================================================
rem  Helpers
rem ===========================================================================

:read_env
rem %1 = key, %2 = value. Skips blanks, # comments and # inline comments.
set "K=%~1"
set "V=%~2"
if not defined K exit /b 0
if "!K:~0,1!"=="#" exit /b 0
for /f "tokens=1 delims= " %%X in ("!K!") do set "K=%%X"
set "V=!V:^"=!"
for /f "tokens=1 delims=#" %%X in ("!V!") do set "V=%%X"
for /f "tokens=* delims= " %%X in ("!V!") do set "V=%%X"
if /i "!K!"=="POSTGRES_DB"            set "DB_NAME=!V!"
if /i "!K!"=="POSTGRES_HOST"          set "DB_HOST=!V!"
if /i "!K!"=="POSTGRES_PORT"          set "DB_PORT=!V!"
if /i "!K!"=="POSTGRES_USER"          set "DB_USER=!V!"
if /i "!K!"=="POSTGRES_PASSWORD"      set "DB_PASS=!V!"
if /i "!K!"=="ECMA_CONNECTION_STRING" set "CONN_STRING=!V!"
exit /b 0

:parse_conn_string
rem Accepts Host=..;Port=..;Database=..;Username=..;Password=..;SSL Mode=..
set "REST=%~1"
:conn_loop
if not defined REST exit /b 0
for /f "tokens=1* delims=;" %%A in ("!REST!") do (
    set "SEG=%%A"
    set "REST=%%B"
)
if not defined SEG exit /b 0
for /f "tokens=1* delims==" %%A in ("!SEG!") do call :conn_pair "%%A" "%%B"
goto conn_loop

:conn_pair
set "CK=%~1"
set "CV=%~2"
if not defined CK exit /b 0
for /f "tokens=1 delims= " %%X in ("!CK!") do set "CK=%%X"
for /f "tokens=* delims= " %%X in ("!CV!") do set "CV=%%X"
if /i "!CK!"=="Database"     set "DB_NAME=!CV!"
if /i "!CK!"=="Host"         set "DB_HOST=!CV!"
if /i "!CK!"=="Server"       set "DB_HOST=!CV!"
if /i "!CK!"=="Port"         set "DB_PORT=!CV!"
if /i "!CK!"=="Username"     set "DB_USER=!CV!"
if /i "!CK!"=="User ID"      set "DB_USER=!CV!"
if /i "!CK!"=="User"         set "DB_USER=!CV!"
if /i "!CK!"=="Password"     set "DB_PASS=!CV!"
if /i "!CK!"=="SSL Mode"     set "SSL_MODE=!CV!"
if /i "!CK!"=="SSLMode"      set "SSL_MODE=!CV!"
exit /b 0
