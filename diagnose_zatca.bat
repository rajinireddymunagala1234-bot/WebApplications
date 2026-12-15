@echo off
REM ============================================
REM ZatcaEInvoiceController - Quick Diagnostic Script
REM ============================================

echo.
echo ============================================
echo ZATCA Controller Deployment Diagnostic
echo ============================================
echo.

set PUBLISH_DIR=D:\INTERFACE\Zatca_puplish

echo [1/7] Checking Publish Directory...
if exist "%PUBLISH_DIR%" (
    echo ? Publish directory exists: %PUBLISH_DIR%
) else (
    echo ? Publish directory NOT FOUND: %PUBLISH_DIR%
    echo Please update PUBLISH_DIR variable in this script
    pause
    exit /b 1
)

echo.
echo [2/7] Checking Main DLL...
if exist "%PUBLISH_DIR%\CoreInterfaceAPI.dll" (
    echo ? CoreInterfaceAPI.dll found
) else (
    echo ? CoreInterfaceAPI.dll NOT FOUND
    echo Please republish the application
    pause
    exit /b 1
)

echo.
echo [3/7] Checking ZATCA SDK DLLs...
set DLL_MISSING=0

if exist "%PUBLISH_DIR%\lib\Zatca.EInvoice.SDK.dll" (
    echo ? Zatca.EInvoice.SDK.dll found
) else (
    echo ? Zatca.EInvoice.SDK.dll NOT FOUND
    set DLL_MISSING=1
)

if exist "%PUBLISH_DIR%\lib\Zatca.EInvoice.SDK.Contracts.dll" (
    echo ? Zatca.EInvoice.SDK.Contracts.dll found
) else (
    echo ? Zatca.EInvoice.SDK.Contracts.dll NOT FOUND
    set DLL_MISSING=1
)

if exist "%PUBLISH_DIR%\lib\Zatca.EInvoice.SDK.Saxon.dll" (
    echo ? Zatca.EInvoice.SDK.Saxon.dll found
) else (
    echo ? Zatca.EInvoice.SDK.Saxon.dll NOT FOUND
    set DLL_MISSING=1
)

if exist "%PUBLISH_DIR%\lib\BouncyCastle.Crypto.dll" (
    echo ? BouncyCastle.Crypto.dll found
) else (
    echo ? BouncyCastle.Crypto.dll NOT FOUND
    set DLL_MISSING=1
)

if exist "%PUBLISH_DIR%\lib\IKVM.ByteCode.dll" (
    echo ? IKVM.ByteCode.dll found
) else (
    echo ? IKVM.ByteCode.dll NOT FOUND
    set DLL_MISSING=1
)

if %DLL_MISSING%==1 (
    echo.
    echo ? CRITICAL: Missing ZATCA SDK DLLs!
    echo.
    echo FIX: Copy lib folder manually:
    echo    xcopy /E /I /Y "D:\INTERFACE\coreinterfaceapi\CoreInterfaceAPI\lib" "%PUBLISH_DIR%\lib"
    echo.
    set /p COPY_NOW="Do you want to copy now? (Y/N): "
    if /i "%COPY_NOW%"=="Y" (
        echo Copying lib folder...
        xcopy /E /I /Y "D:\INTERFACE\coreinterfaceapi\CoreInterfaceAPI\lib" "%PUBLISH_DIR%\lib"
        echo ? Copy completed
    )
)

echo.
echo [4/7] Checking Configuration Files...
if exist "%PUBLISH_DIR%\appsettings.json" (
    echo ? appsettings.json found
    findstr /C:"DefaultConnection" "%PUBLISH_DIR%\appsettings.json" >nul 2>&1
    if %ERRORLEVEL%==0 (
        echo ? Connection string configured
    ) else (
        echo ? Connection string not found in appsettings.json
    )
) else (
    echo ? appsettings.json NOT FOUND
)

echo.
echo [5/7] Checking Log Directory...
if exist "%PUBLISH_DIR%\LogFile1" (
    echo ? LogFile1 directory exists
) else (
    echo ? LogFile1 directory not found (will be created on first run)
)

echo.
echo [6/7] Checking Recent Logs...
if exist "%PUBLISH_DIR%\LogFile1\ZatcaEI.txt" (
    echo ? ZatcaEI.txt log found
    echo Last 5 lines:
    echo ----------------
    powershell -Command "Get-Content '%PUBLISH_DIR%\LogFile1\ZatcaEI.txt' -Tail 5"
    echo ----------------
) else (
    echo ? No ZatcaEI.txt log found yet
)

if exist "%PUBLISH_DIR%\LogFile1\CustomAuthorization.txt" (
    echo ? CustomAuthorization.txt log found
    echo Last 5 lines:
    echo ----------------
    powershell -Command "Get-Content '%PUBLISH_DIR%\LogFile1\CustomAuthorization.txt' -Tail 5"
    echo ----------------
) else (
    echo ? No CustomAuthorization.txt log found yet
)

echo.
echo [7/7] Testing API Endpoint...
set /p API_URL="Enter API URL (e.g., http://localhost:5000): "
echo Testing GET %API_URL%/api/ZatcaEInvoice/Get
curl -s "%API_URL%/api/ZatcaEInvoice/Get" 2>nul
if %ERRORLEVEL%==0 (
    echo.
    echo ? API responded
    echo.
    echo Testing Health Endpoint...
    curl -s "%API_URL%/api/ZatcaEInvoice/Health" 2>nul
    echo.
) else (
    echo ? API did not respond
    echo Check if the application is running
)

echo.
echo ============================================
echo Diagnostic Complete
echo ============================================
echo.
echo Common Issues and Fixes:
echo 1. Missing DLLs: Copy lib folder manually or republish
echo 2. Connection Issues: Check appsettings.json connection string
echo 3. IIS Not Started: Run 'iisreset' or start application pool
echo 4. .NET 8 Not Installed: Install .NET 8 Hosting Bundle
echo 5. Check Logs: Review LogFile1\ZatcaEI.txt for errors
echo.
pause
