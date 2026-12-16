@echo off
setlocal EnableExtensions EnableDelayedExpansion

set "SCRIPT_DIR=%~dp0"
if "%SCRIPT_DIR:~-1%"=="\" set "SCRIPT_DIR=%SCRIPT_DIR:~0,-1%"

set "INPUT="
set "OUTPUT="
set "REF_DOC=%SCRIPT_DIR%\reference.docx"
set "REF_EXPLICIT=0"
set "LUA_FILTER=%SCRIPT_DIR%\src\filter.lua"
set "REF_SCRIPT=%SCRIPT_DIR%\src\reference_format.py"
set "POST_SCRIPT=%SCRIPT_DIR%\src\postprocess.py"
set "UPDATE_REF=0"
set "FORMAT=default"
set "FORMAT_EXPLICIT=0"

if "%~1"=="" goto :show_help

:parse_args
if "%~1"=="" goto :args_done
if /I "%~1"=="-h" goto :show_help
if /I "%~1"=="--help" goto :show_help
if "%~1"=="/?" goto :show_help
if /I "%~1"=="--demo" goto :run_demo
if /I "%~1"=="--setup" goto :run_setup
if /I "%~1"=="--config" goto :run_setup

if /I "%~1"=="-i" (
  if "%~2"=="" (
    echo Error: Missing value for %~1 >&2
    exit /b 1
  )
  set "INPUT=%~2"
  shift
  shift
  goto :parse_args
)
if /I "%~1"=="--input" (
  if "%~2"=="" (
    echo Error: Missing value for %~1 >&2
    exit /b 1
  )
  set "INPUT=%~2"
  shift
  shift
  goto :parse_args
)
if /I "%~1"=="-o" (
  if "%~2"=="" (
    echo Error: Missing value for %~1 >&2
    exit /b 1
  )
  set "OUTPUT=%~2"
  shift
  shift
  goto :parse_args
)
if /I "%~1"=="--output" (
  if "%~2"=="" (
    echo Error: Missing value for %~1 >&2
    exit /b 1
  )
  set "OUTPUT=%~2"
  shift
  shift
  goto :parse_args
)
if /I "%~1"=="-r" (
  if "%~2"=="" (
    echo Error: Missing value for %~1 >&2
    exit /b 1
  )
  set "REF_DOC=%~2"
  set "REF_EXPLICIT=1"
  shift
  shift
  goto :parse_args
)
if /I "%~1"=="--reference" (
  if "%~2"=="" (
    echo Error: Missing value for %~1 >&2
    exit /b 1
  )
  set "REF_DOC=%~2"
  set "REF_EXPLICIT=1"
  shift
  shift
  goto :parse_args
)
if /I "%~1"=="-f" (
  if "%~2"=="" (
    echo Error: Missing value for %~1 >&2
    exit /b 1
  )
  set "LUA_FILTER=%~2"
  shift
  shift
  goto :parse_args
)
if /I "%~1"=="--filter" (
  if "%~2"=="" (
    echo Error: Missing value for %~1 >&2
    exit /b 1
  )
  set "LUA_FILTER=%~2"
  shift
  shift
  goto :parse_args
)
if /I "%~1"=="--format" (
  if "%~2"=="" (
    echo Error: Missing value for %~1 >&2
    exit /b 1
  )
  set "FORMAT=%~2"
  set "FORMAT_EXPLICIT=1"
  shift
  shift
  goto :parse_args
)
if /I "%~1"=="--update-reference" (
  set "UPDATE_REF=1"
  shift
  goto :parse_args
)

set "ARG=%~1"
if "!ARG:~0,1!"=="-" (
  echo Error: Unknown option: %~1 ^(run with --help for usage^) >&2
  exit /b 1
)

if not defined INPUT (
  set "INPUT=%~1"
) else if not defined OUTPUT (
  set "OUTPUT=%~1"
) else (
  echo Error: Unexpected positional argument: %~1 >&2
  exit /b 1
)
shift
goto :parse_args

:args_done

rem ------------------------------------------------------------------
rem Dependency checks
rem ------------------------------------------------------------------
where pandoc >nul 2>&1
if errorlevel 1 (
  echo Error: pandoc is not installed or not in PATH. Install Pandoc ^>= 3.0 ^(https://pandoc.org/installing.html^). >&2
  exit /b 1
)

set "PANDOC_VER="
for /f "tokens=2" %%V in ('pandoc --version 2^>nul') do (
  if not defined PANDOC_VER set "PANDOC_VER=%%V"
)
if not defined PANDOC_VER (
  echo Error: Failed to determine Pandoc version. >&2
  exit /b 1
)
for /f "delims=." %%M in ("!PANDOC_VER!") do set "PANDOC_MAJOR=%%M"
if !PANDOC_MAJOR! LSS 3 (
  echo Error: Pandoc ^>= 3.0 is required ^(found: !PANDOC_VER!^). >&2
  exit /b 1
)

set "PYTHON_CMD="
py -3 -c "import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)" >nul 2>&1
if not errorlevel 1 set "PYTHON_CMD=py -3"

if not defined PYTHON_CMD (
  python -c "import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)" >nul 2>&1
  if not errorlevel 1 set "PYTHON_CMD=python"
)

if not defined PYTHON_CMD (
  python3 -c "import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)" >nul 2>&1
  if not errorlevel 1 set "PYTHON_CMD=python3"
)

if not defined PYTHON_CMD (
  echo Error: Python 3 is required but was not found in PATH. Install Python 3 from https://www.python.org/downloads/. >&2
  exit /b 1
)

%PYTHON_CMD% -c "import re, sys, zipfile, shutil, os" >nul 2>&1
if errorlevel 1 (
  echo Error: Python 3 is missing required standard library modules ^(re, sys, zipfile, shutil, os^). >&2
  exit /b 1
)

rem ------------------------------------------------------------------
rem Resolve defaults and validate files
rem ------------------------------------------------------------------
if not defined INPUT set "INPUT=%SCRIPT_DIR%\examples\demo.md"

if not exist "%INPUT%" (
  echo Error: Input file not found: %INPUT% >&2
  exit /b 1
)
if "%REF_EXPLICIT%"=="1" (
  if not exist "%REF_DOC%" (
    echo Error: Reference file not found: %REF_DOC% >&2
    exit /b 1
  )
)
if not exist "%LUA_FILTER%" (
  echo Error: Lua filter not found: %LUA_FILTER% >&2
  exit /b 1
)
if not exist "%REF_SCRIPT%" (
  echo Error: Reference patch script not found: %REF_SCRIPT% >&2
  exit /b 1
)
if not exist "%POST_SCRIPT%" (
  echo Error: Postprocess script not found: %POST_SCRIPT% >&2
  exit /b 1
)

for %%I in ("%INPUT%") do (
  set "INPUT_DIR=%%~dpI"
  set "INPUT_NAME=%%~nI"
)
if "%INPUT_DIR:~-1%"=="\" set "INPUT_DIR=%INPUT_DIR:~0,-1%"

if not defined OUTPUT set "OUTPUT=%SCRIPT_DIR%\output\%INPUT_NAME%.docx"

for %%O in ("%OUTPUT%") do set "OUTPUT_DIR=%%~dpO"
if "%OUTPUT_DIR:~-1%"=="\" set "OUTPUT_DIR=%OUTPUT_DIR:~0,-1%"
if not exist "%OUTPUT_DIR%" mkdir "%OUTPUT_DIR%"

rem ------------------------------------------------------------------
rem Run pipeline
rem ------------------------------------------------------------------
set "TMP_REF=%TEMP%\md_to_penda_ref_%RANDOM%_%RANDOM%.docx"

echo [1/3] Patching reference styles...
if "%FORMAT_EXPLICIT%"=="1" goto :skip_detect
for /f "usebackq delims=" %%F in (`%PYTHON_CMD% "%REF_SCRIPT%" --detect-format "%INPUT%"`) do set "FORMAT=%%F"
:skip_detect
set "REF_FLAG="
if /I "%FORMAT%"=="bab" set "REF_FLAG=--bab"
%PYTHON_CMD% "%REF_SCRIPT%" %REF_FLAG% "%REF_DOC%" "%TMP_REF%"
if errorlevel 1 goto :fail

if "%UPDATE_REF%"=="1" (
  copy /y "%TMP_REF%" "%REF_DOC%" >nul
  if errorlevel 1 goto :fail
)

set "HIGHLIGHT_FLAG=--no-highlight"
pandoc --help | findstr /C:"--syntax-highlighting" >nul 2>&1
if not errorlevel 1 set "HIGHLIGHT_FLAG=--syntax-highlighting=none"

set "RESOURCE_PATH=%INPUT_DIR%;%SCRIPT_DIR%;%SCRIPT_DIR%\assets;%SCRIPT_DIR%\examples"

echo [2/3] Converting Markdown to DOCX...
set "FORMAT_ARG="
if "%FORMAT_EXPLICIT%"=="1" set "FORMAT_ARG=-M format=%FORMAT%"
pandoc "%INPUT%" --reference-doc="%TMP_REF%" --lua-filter="%LUA_FILTER%" --citeproc --resource-path="%RESOURCE_PATH%" %FORMAT_ARG% %HIGHLIGHT_FLAG% -o "%OUTPUT%"
if errorlevel 1 goto :fail

echo [3/3] Post-processing list indentation...
%PYTHON_CMD% "%POST_SCRIPT%" "%OUTPUT%"
if errorlevel 1 goto :fail

if exist "%TMP_REF%" del /f /q "%TMP_REF%" >nul 2>&1
echo Done: %OUTPUT%
exit /b 0

:fail
if exist "%TMP_REF%" del /f /q "%TMP_REF%" >nul 2>&1
exit /b 1

:run_demo
call "%~f0" -i "%SCRIPT_DIR%\examples\demo.md" -o "%SCRIPT_DIR%\output\demo.docx"
if errorlevel 1 exit /b 1
call "%~f0" -i "%SCRIPT_DIR%\examples\demo_bab.md" -o "%SCRIPT_DIR%\output\demo_bab.docx"
exit /b %errorlevel%

:run_setup
echo [1/2] Checking dependencies...
set "NEED_PANDOC=0"
set "NEED_PYTHON=0"

:setup_check
set "NEED_PANDOC=0"
set "NEED_PYTHON=0"
where pandoc >nul 2>&1
if errorlevel 1 (
  echo   MISSING: pandoc ^(^>= 3.0^) >&2
  set "NEED_PANDOC=1"
) else (
  set "PVER="
  for /f "tokens=2" %%V in ('pandoc --version 2^>nul') do (
    if not defined PVER set "PVER=%%V"
  )
  for /f "delims=." %%M in ("!PVER!") do set "PMAJOR=%%M"
  if !PMAJOR! LSS 3 (
    echo   FAIL: pandoc ^>= 3.0 required ^(found: !PVER!^) >&2
    set "NEED_PANDOC=1"
  ) else (
    echo   OK: pandoc !PVER!
  )
)

set "PY_SETUP="
py -3 -c "import sys; sys.exit(0 if sys.version_info[0]==3 else 1)" >nul 2>&1
if not errorlevel 1 set "PY_SETUP=py -3"
if not defined PY_SETUP (
  python -c "import sys; sys.exit(0 if sys.version_info[0]==3 else 1)" >nul 2>&1
  if not errorlevel 1 set "PY_SETUP=python"
)
if not defined PY_SETUP (
  python3 -c "import sys; sys.exit(0 if sys.version_info[0]==3 else 1)" >nul 2>&1
  if not errorlevel 1 set "PY_SETUP=python3"
)
if defined PY_SETUP (
  echo   OK: Python 3 ^(!PY_SETUP!^)
) else (
  echo   MISSING: Python 3 >&2
  set "NEED_PYTHON=1"
)

if "%NEED_PANDOC%%NEED_PYTHON%"=="00" goto :setup_csl

where winget >nul 2>&1
if errorlevel 1 (
  echo winget not found. Install Pandoc ^>= 3.0 and Python 3 manually. >&2
  exit /b 1
)

echo.
set "ANS="
set /p "ANS=Install missing dependencies with winget now? [y/N] "
if /I not "%ANS%"=="y" if /I not "%ANS%"=="yes" (
  echo Aborted. Install manually with: >&2
  if "%NEED_PANDOC%"=="1" echo   winget install JohnMacFarlane.Pandoc >&2
  if "%NEED_PYTHON%"=="1" echo   winget install Python.Python.3.12 >&2
  exit /b 1
)

if "%NEED_PANDOC%"=="1" (
  winget install --accept-package-agreements --accept-source-agreements -e --id JohnMacFarlane.Pandoc
  if errorlevel 1 exit /b 1
)
if "%NEED_PYTHON%"=="1" (
  winget install --accept-package-agreements --accept-source-agreements -e --id Python.Python.3.12
  if errorlevel 1 exit /b 1
)

echo Refreshing PATH from Windows Registry...
for /f "usebackq delims=" %%P in (`powershell -NoProfile -Command "[Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')"`) do set "PATH=%%P"

set "NEED_PANDOC=0"
set "NEED_PYTHON=0"
where pandoc >nul 2>&1 || set "NEED_PANDOC=1"
py -3 -c "import sys; sys.exit(0 if sys.version_info[0]==3 else 1)" >nul 2>&1 || python -c "import sys; sys.exit(0 if sys.version_info[0]==3 else 1)" >nul 2>&1 || set "NEED_PYTHON=1"
if not "%NEED_PANDOC%%NEED_PYTHON%"=="00" (
  echo Dependencies still not found on PATH after install. Open a new terminal and re-run --setup. >&2
  exit /b 1
)

:setup_csl

echo [2/2] Checking CSL styles in src\csl\...
set "CSL_DIR=%SCRIPT_DIR%\src\csl"
if not exist "%CSL_DIR%" mkdir "%CSL_DIR%"
set "BASE_URL=https://raw.githubusercontent.com/citation-style-language/styles/master"
for %%P in (
  "apa.csl:apa.csl"
  "mla.csl:modern-language-association.csl"
  "chicago-note.csl:chicago-notes-bibliography.csl"
  "chicago-author-date.csl:chicago-author-date.csl"
  "harvard.csl:harvard-cite-them-right.csl"
  "ieee.csl:ieee.csl"
) do (
  for /f "tokens=1,2 delims=:" %%A in ("%%~P") do (
    if exist "%CSL_DIR%\%%A" (
      echo   OK: %%A ^(already present^)
    ) else (
      echo   Downloading %%A...
      powershell -NoProfile -Command "Invoke-WebRequest -Uri '%BASE_URL%/%%B' -OutFile '%CSL_DIR%\%%A'"
      if errorlevel 1 (
        echo   FAIL: could not download %%A >&2
        exit /b 1
      )
    )
  )
)
echo Setup complete!
exit /b 0

:show_help
echo Usage: %~nx0 [OPTIONS] [INPUT.md] [OUTPUT.docx]
echo.
echo Convert a Markdown file to a formatted Word (.docx) document.
echo.
echo Options:
echo   -i, --input FILE         Input Markdown file (default: examples\demo.md)
echo   -o, --output FILE        Output .docx file (default: output\^<input_name^>.docx)
echo   -r, --reference FILE     Reference .docx template (default: reference.docx)
echo   -f, --filter FILE        Pandoc Lua filter (default: src\filter.lua)
echo       --format MODE        Format mode: default ^| bab ^(default: default^)
echo       --update-reference   Also overwrite the reference .docx with patched styles
echo       --demo               Build examples\demo.md and examples\demo_bab.md
echo       --setup              Check dependencies and download CSL styles into src\csl\
echo   -h, --help               Show this help message and exit
echo.
echo Examples:
echo   %~nx0 --setup
echo   %~nx0 --demo
echo   %~nx0 laporan.md
echo   %~nx0 -i laporan.md -o output\laporan_final.docx
exit /b 0
