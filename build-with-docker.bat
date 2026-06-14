@echo off
echo ========================================================
echo NovOS ISO Builder (Docker Edition)
echo ========================================================
echo.
echo Make sure Docker Desktop is running.
echo This will build the novos.iso in the output directory.
echo.

if not exist "output" mkdir output

docker build -t novos-builder .
if %errorlevel% neq 0 (
    echo [ERROR] Failed to build Docker image.
    pause
    exit /b %errorlevel%
)

docker run --rm -v "%CD%\output:/build/output" -v "%CD%\..\index.html:/build/index.html" novos-builder
if %errorlevel% neq 0 (
    echo [ERROR] Failed to run Docker container.
    pause
    exit /b %errorlevel%
)

echo.
echo [SUCCESS] ISO successfully created at iso-build\output\novos.iso
pause
