# ============================================
# ZatcaEInvoiceController - PowerShell Diagnostic Script
# ============================================

Write-Host "`n============================================" -ForegroundColor Cyan
Write-Host "ZATCA Controller Deployment Diagnostic" -ForegroundColor Cyan
Write-Host "============================================`n" -ForegroundColor Cyan

$publishDir = "D:\INTERFACE\Zatca_puplish"
$sourceDir = "D:\INTERFACE\coreinterfaceapi\CoreInterfaceAPI"

# Test 1: Check Publish Directory
Write-Host "[1/8] Checking Publish Directory..." -ForegroundColor Yellow
if (Test-Path $publishDir) {
    Write-Host "? Publish directory exists: $publishDir" -ForegroundColor Green
} else {
    Write-Host "? Publish directory NOT FOUND: $publishDir" -ForegroundColor Red
    Write-Host "Please update `$publishDir variable or check publish location" -ForegroundColor Red
    exit 1
}

# Test 2: Check Main DLL
Write-Host "`n[2/8] Checking Main Application DLL..." -ForegroundColor Yellow
$mainDll = Join-Path $publishDir "CoreInterfaceAPI.dll"
if (Test-Path $mainDll) {
    $fileInfo = Get-Item $mainDll
    Write-Host "? CoreInterfaceAPI.dll found" -ForegroundColor Green
    Write-Host "  Size: $($fileInfo.Length) bytes" -ForegroundColor Gray
    Write-Host "  Modified: $($fileInfo.LastWriteTime)" -ForegroundColor Gray
} else {
    Write-Host "? CoreInterfaceAPI.dll NOT FOUND" -ForegroundColor Red
    exit 1
}

# Test 3: Check ZATCA SDK DLLs
Write-Host "`n[3/8] Checking ZATCA SDK DLLs..." -ForegroundColor Yellow
$requiredDlls = @(
    "lib\Zatca.EInvoice.SDK.dll",
    "lib\Zatca.EInvoice.SDK.Contracts.dll",
    "lib\Zatca.EInvoice.SDK.Saxon.dll",
    "lib\BouncyCastle.Crypto.dll",
    "lib\IKVM.ByteCode.dll"
)

$missingDlls = @()
foreach ($dll in $requiredDlls) {
    $dllPath = Join-Path $publishDir $dll
    if (Test-Path $dllPath) {
        Write-Host "? $dll found" -ForegroundColor Green
    } else {
        Write-Host "? $dll NOT FOUND" -ForegroundColor Red
        $missingDlls += $dll
    }
}

if ($missingDlls.Count -gt 0) {
    Write-Host "`n? CRITICAL: Missing $($missingDlls.Count) DLL(s)!" -ForegroundColor Red
    Write-Host "`nFIX OPTIONS:" -ForegroundColor Yellow
    Write-Host "1. Republish with updated .csproj" -ForegroundColor White
    Write-Host "2. Copy lib folder manually" -ForegroundColor White
    
    $copyNow = Read-Host "`nDo you want to copy lib folder now? (Y/N)"
    if ($copyNow -eq 'Y' -or $copyNow -eq 'y') {
        $sourceLib = Join-Path $sourceDir "lib"
        $destLib = Join-Path $publishDir "lib"
        
        if (Test-Path $sourceLib) {
            Write-Host "Copying lib folder..." -ForegroundColor Yellow
            Copy-Item -Path $sourceLib -Destination $destLib -Recurse -Force
            Write-Host "? Copy completed" -ForegroundColor Green
        } else {
            Write-Host "? Source lib folder not found: $sourceLib" -ForegroundColor Red
        }
    }
}

# Test 4: Check Configuration Files
Write-Host "`n[4/8] Checking Configuration Files..." -ForegroundColor Yellow
$appSettings = Join-Path $publishDir "appsettings.json"
if (Test-Path $appSettings) {
    Write-Host "? appsettings.json found" -ForegroundColor Green
    
    $config = Get-Content $appSettings -Raw | ConvertFrom-Json
    if ($config.ConnectionStrings.DefaultConnection) {
        Write-Host "? Connection string configured" -ForegroundColor Green
        $connStr = $config.ConnectionStrings.DefaultConnection
        if ($connStr -match "Server=([^;]+)") {
            Write-Host "  Server: $($matches[1])" -ForegroundColor Gray
        }
        if ($connStr -match "Database=([^;]+)") {
            Write-Host "  Database: $($matches[1])" -ForegroundColor Gray
        }
    } else {
        Write-Host "? Connection string not configured" -ForegroundColor Yellow
    }
} else {
    Write-Host "? appsettings.json NOT FOUND" -ForegroundColor Red
}

# Test 5: Check web.config
Write-Host "`n[5/8] Checking IIS Configuration..." -ForegroundColor Yellow
$webConfig = Join-Path $publishDir "web.config"
if (Test-Path $webConfig) {
    Write-Host "? web.config found" -ForegroundColor Green
    [xml]$webConfigXml = Get-Content $webConfig
    $aspNetCore = $webConfigXml.configuration.location.'system.webServer'.aspNetCore
    if ($aspNetCore) {
        Write-Host "  Process Path: $($aspNetCore.processPath)" -ForegroundColor Gray
        Write-Host "  Hosting Model: $($aspNetCore.hostingModel)" -ForegroundColor Gray
    }
} else {
    Write-Host "? web.config not found (OK if not using IIS)" -ForegroundColor Yellow
}

# Test 6: Check Log Directory and Recent Logs
Write-Host "`n[6/8] Checking Log Directory..." -ForegroundColor Yellow
$logDir = Join-Path $publishDir "LogFile1"
if (Test-Path $logDir) {
    Write-Host "? LogFile1 directory exists" -ForegroundColor Green
    
    $zatcaLog = Join-Path $logDir "ZatcaEI.txt"
    if (Test-Path $zatcaLog) {
        Write-Host "`n? ZatcaEI.txt log found" -ForegroundColor Green
        Write-Host "  Last modified: $((Get-Item $zatcaLog).LastWriteTime)" -ForegroundColor Gray
        Write-Host "`n  Last 5 lines:" -ForegroundColor Gray
        Write-Host "  ----------------" -ForegroundColor DarkGray
        Get-Content $zatcaLog -Tail 5 | ForEach-Object { Write-Host "  $_" -ForegroundColor Gray }
        Write-Host "  ----------------" -ForegroundColor DarkGray
    } else {
        Write-Host "? No ZatcaEI.txt log found yet" -ForegroundColor Yellow
    }
    
    $authLog = Join-Path $logDir "CustomAuthorization.txt"
    if (Test-Path $authLog) {
        Write-Host "`n? CustomAuthorization.txt log found" -ForegroundColor Green
        Write-Host "  Last modified: $((Get-Item $authLog).LastWriteTime)" -ForegroundColor Gray
        Write-Host "`n  Last 5 lines:" -ForegroundColor Gray
        Write-Host "  ----------------" -ForegroundColor DarkGray
        Get-Content $authLog -Tail 5 | ForEach-Object { Write-Host "  $_" -ForegroundColor Gray }
        Write-Host "  ----------------" -ForegroundColor DarkGray
    } else {
        Write-Host "? No CustomAuthorization.txt log found yet" -ForegroundColor Yellow
    }
} else {
    Write-Host "? LogFile1 directory not found (will be created on first run)" -ForegroundColor Yellow
}

# Test 7: Check .NET Runtime
Write-Host "`n[7/8] Checking .NET Runtime..." -ForegroundColor Yellow
try {
    $dotnetVersion = dotnet --version
    Write-Host "? .NET SDK installed: $dotnetVersion" -ForegroundColor Green
    
    $runtimes = dotnet --list-runtimes | Select-String "Microsoft.AspNetCore.App"
    $net8Runtime = $runtimes | Select-String "8\."
    if ($net8Runtime) {
        Write-Host "? ASP.NET Core 8.x runtime found" -ForegroundColor Green
    } else {
        Write-Host "? ASP.NET Core 8.x runtime not found" -ForegroundColor Yellow
        Write-Host "  Install from: https://dotnet.microsoft.com/download/dotnet/8.0" -ForegroundColor Gray
    }
} catch {
    Write-Host "? .NET SDK not found in PATH" -ForegroundColor Yellow
}

# Test 8: Test API Endpoint
Write-Host "`n[8/8] Testing API Endpoint..." -ForegroundColor Yellow
$apiUrl = Read-Host "Enter API URL (press Enter for http://localhost:5000)"
if ([string]::IsNullOrWhiteSpace($apiUrl)) {
    $apiUrl = "http://localhost:5000"
}

Write-Host "Testing GET $apiUrl/api/ZatcaEInvoice/Get" -ForegroundColor Gray
try {
    $response = Invoke-WebRequest -Uri "$apiUrl/api/ZatcaEInvoice/Get" -UseBasicParsing -ErrorAction Stop
    Write-Host "? API responded with status: $($response.StatusCode)" -ForegroundColor Green
    Write-Host "  Response: $($response.Content)" -ForegroundColor Gray
    
    Write-Host "`nTesting Health Endpoint..." -ForegroundColor Gray
    $healthResponse = Invoke-WebRequest -Uri "$apiUrl/api/ZatcaEInvoice/Health" -UseBasicParsing -ErrorAction Stop
    Write-Host "? Health check responded with status: $($healthResponse.StatusCode)" -ForegroundColor Green
    $healthJson = $healthResponse.Content | ConvertFrom-Json
    Write-Host "  Environment: $($healthJson.environment)" -ForegroundColor Gray
    Write-Host "  Connection String: $($healthJson.connStr)" -ForegroundColor Gray
    Write-Host "  Customer ID: $($healthJson.customerId)" -ForegroundColor Gray
    
} catch {
    Write-Host "? API did not respond" -ForegroundColor Red
    Write-Host "  Error: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "`n  Possible causes:" -ForegroundColor Yellow
    Write-Host "  - Application not running" -ForegroundColor Gray
    Write-Host "  - Wrong URL" -ForegroundColor Gray
    Write-Host "  - Firewall blocking" -ForegroundColor Gray
    Write-Host "  - IIS/Kestrel not started" -ForegroundColor Gray
}

# Summary
Write-Host "`n============================================" -ForegroundColor Cyan
Write-Host "Diagnostic Complete" -ForegroundColor Cyan
Write-Host "============================================`n" -ForegroundColor Cyan

Write-Host "Common Issues and Fixes:" -ForegroundColor Yellow
Write-Host "1. Missing DLLs:" -ForegroundColor White -NoNewline
Write-Host " Copy lib folder or republish with updated .csproj" -ForegroundColor Gray
Write-Host "2. Connection Issues:" -ForegroundColor White -NoNewline
Write-Host " Verify appsettings.json connection string" -ForegroundColor Gray
Write-Host "3. IIS Issues:" -ForegroundColor White -NoNewline
Write-Host " Run 'iisreset' or restart application pool" -ForegroundColor Gray
Write-Host "4. Runtime Missing:" -ForegroundColor White -NoNewline
Write-Host " Install .NET 8 Hosting Bundle" -ForegroundColor Gray
Write-Host "5. Authentication:" -ForegroundColor White -NoNewline
Write-Host " Check TBL_CUSTOMERS table for valid AUTH_KEY/AUTH_PWD" -ForegroundColor Gray
Write-Host "6. Check Logs:" -ForegroundColor White -NoNewline
Write-Host " Review LogFile1\ZatcaEI.txt for detailed errors`n" -ForegroundColor Gray

Write-Host "Press any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
