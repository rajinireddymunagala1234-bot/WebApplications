# ZatcaEInvoiceController Deployment Checklist

## Issue Analysis
Your ZatcaEInvoiceController is not working after publish while other 3 controllers work fine. Here are the potential issues and solutions:

---

## ? Critical Issues to Check

### 1. **DLL References Not Copied to Publish Directory**

**Problem:** The Zatca SDK DLLs in the `lib` folder may not be copied during publish.

**Solution:**
Edit `CoreInterfaceAPI.csproj` and ensure all DLLs have `CopyToOutputDirectory` set:

```xml
<ItemGroup>
  <Reference Include="BouncyCastle.Crypto">
    <HintPath>lib\BouncyCastle.Crypto.dll</HintPath>
    <Private>True</Private>
  </Reference>
  <Reference Include="Zatca.EInvoice.SDK">
    <HintPath>lib\Zatca.EInvoice.SDK.dll</HintPath>
    <Private>True</Private>
  </Reference>
  <Reference Include="Zatca.EInvoice.SDK.Contracts">
    <HintPath>lib\Zatca.EInvoice.SDK.Contracts.dll</HintPath>
    <Private>True</Private>
  </Reference>
  <Reference Include="Zatca.EInvoice.SDK.Saxon">
    <HintPath>lib\Zatca.EInvoice.SDK.Saxon.dll</HintPath>
    <Private>True</Private>
  </Reference>
</ItemGroup>

<!-- Add this to ensure lib folder is copied -->
<ItemGroup>
  <None Include="lib\**\*.*">
    <CopyToOutputDirectory>PreserveNewest</CopyToOutputDirectory>
  </None>
</ItemGroup>
```

**Verification:**
After publish, check if these DLLs exist in `D:\INTERFACE\Zatca_puplish\`:
- BouncyCastle.Crypto.dll
- Zatca.EInvoice.SDK.dll
- Zatca.EInvoice.SDK.Contracts.dll
- Zatca.EInvoice.SDK.Saxon.dll

---

### 2. **Missing IKVM.ByteCode.dll**

**Problem:** Zatca.EInvoice.SDK.Saxon.dll depends on IKVM.ByteCode.dll which might not be referenced properly.

**Solution:**
Add explicit reference in `.csproj`:

```xml
<Reference Include="IKVM.ByteCode">
  <HintPath>lib\IKVM.ByteCode.dll</HintPath>
  <Private>True</Private>
</Reference>
```

---

### 3. **GlobalData Not Initialized on Server**

**Problem:** `GlobalData.ConnStr` may not be set correctly after deployment.

**Current Code in Program.cs:**
```csharp
GlobalData.ConnStr = builder.Configuration.GetConnectionString("DefaultConnection") ?? "";
```

**Issues:**
- Only sets the default connection string
- CustomAuthorization overwrites it per request
- If authentication fails, GlobalData might have invalid values

**Solution:**
Ensure `appsettings.json` on the server has the correct connection string.

**Server Path:** Check if `D:\INTERFACE\Zatca_puplish\appsettings.json` exists and has:
```json
{
  "ConnectionStrings": {
    "DefaultConnection": "Server=192.168.1.194,1921;Database=TIMEDAMMAMRESIDENCE;User Id=sa;Password=infosqlwinsar;TrustServerCertificate=True;"
  }
}
```

---

### 4. **Database Permissions Issue**

**Problem:** The SQL user may not have permissions on the required tables.

**Required Tables:**
- `TBL_CUSTOMERS` - For authentication and ZATCA config
- `TBL_INVOICES` - For saving invoice data

**SQL to Check Permissions:**
```sql
-- Check if tables exist
SELECT * FROM INFORMATION_SCHEMA.TABLES 
WHERE TABLE_NAME IN ('TBL_CUSTOMERS', 'TBL_INVOICES')

-- Check if user has access
SELECT * FROM TBL_CUSTOMERS WHERE 1=0
SELECT * FROM TBL_INVOICES WHERE 1=0
```

---

### 5. **Authentication Header Not Received**

**Problem:** CustomAuthorization filter requires Basic Auth header, but it might not be passed correctly on the server.

**Test Without Auth First:**
Temporarily disable auth on the GET endpoint to verify the controller works:

```csharp
// In ZatcaEInvoiceController.cs
[HttpGet]
[Route("Get")]
// Remove [ServiceFilter(typeof(CustomAuthorization))] temporarily
public string Get()
{
    string dd = "";
    _common.LogFileErrInv("step", "ZatcaEI");
    return "Welcome to CoreInterfaceAPI & ZatcaEInvoiceController1";
}
```

**Test URL:** `http://your-server/api/ZatcaEInvoice/Get`

If this works, authentication is the issue.

---

### 6. **Missing Helper Files**

**Problem:** Helper classes might not be included in publish.

**Required Files:**
- `Helpers/zUtility.cs`
- `Helpers/clsxmls.cs`
- `Models/GlobalData.cs`
- `Models/ZatcaModels.cs`
- `Filters/CustomAuthorization.cs`

**Verification:**
Check if these files exist in publish directory structure:
```
D:\INTERFACE\Zatca_puplish\
??? CoreInterfaceAPI.dll
??? Helpers\
?   ??? zUtility.cs (compiled into DLL)
?   ??? clsxmls.cs (compiled into DLL)
??? Models\
?   ??? GlobalData.cs (compiled into DLL)
?   ??? ZatcaModels.cs (compiled into DLL)
??? Filters\
    ??? CustomAuthorization.cs (compiled into DLL)
```

---

### 7. **IIS Configuration Issues (If using IIS)**

**Problem:** IIS might not be configured to handle the requests.

**Solutions:**

1. **Install .NET 8 Hosting Bundle:**
   - Download from: https://dotnet.microsoft.com/download/dotnet/8.0
   - Install ASP.NET Core Runtime 8.0.x Hosting Bundle
   - Restart IIS: `iisreset`

2. **Application Pool Settings:**
   - Set .NET CLR Version to: **No Managed Code**
   - Set Managed Pipeline Mode to: **Integrated**

3. **web.config (Auto-generated during publish):**
   Should contain:
   ```xml
   <aspNetCore processPath="dotnet" 
               arguments=".\CoreInterfaceAPI.dll" 
               stdoutLogEnabled="true" 
               stdoutLogFile=".\logs\stdout" 
               hostingModel="inprocess" />
   ```

---

### 8. **Environment Variables**

**Problem:** Production environment might have different settings.

**Check:**
1. Environment is set to `Production` on server
2. `appsettings.Production.json` is included in publish (if exists)
3. Environment-specific connection strings are correct

**Create appsettings.Production.json:**
```json
{
  "ConnectionStrings": {
    "DefaultConnection": "Server=PROD_SERVER;Database=PROD_DB;User Id=sa;Password=PROD_PASSWORD;TrustServerCertificate=True;"
  },
  "Logging": {
    "LogLevel": {
      "Default": "Warning",
      "Microsoft.AspNetCore": "Warning"
    }
  }
}
```

---

### 9. **Logging and Error Tracking**

**Problem:** Can't see actual error on server.

**Solution: Enable Detailed Logging**

Add to `Program.cs` (before `app.Run()`):

```csharp
// Enable detailed error pages in Production (temporarily for debugging)
app.UseDeveloperExceptionPage();

// Or add custom error handling
app.UseExceptionHandler(errorApp =>
{
    errorApp.Run(async context =>
    {
        context.Response.StatusCode = 500;
        context.Response.ContentType = "application/json";
        
        var exceptionHandlerPathFeature = 
            context.Features.Get<Microsoft.AspNetCore.Diagnostics.IExceptionHandlerPathFeature>();
        
        var error = new 
        {
            error = exceptionHandlerPathFeature?.Error?.Message ?? "Unknown error",
            stackTrace = exceptionHandlerPathFeature?.Error?.StackTrace
        };
        
        await context.Response.WriteAsJsonAsync(error);
    });
});
```

**Check LogFiles:**
The controller uses `_common.LogFileErrInv()` which creates logs in:
```
D:\INTERFACE\Zatca_puplish\LogFile1\ZatcaEI.txt
D:\INTERFACE\Zatca_puplish\LogFile1\CustomAuthorization.txt
```

Check these files for errors.

---

### 10. **Dependency Injection Not Registered**

**Problem:** Services used by ZatcaEInvoiceController might not be registered.

**Current Program.cs has:**
```csharp
builder.Services.AddTransient<ICommon, Common>();
builder.Services.AddScoped<CustomAuthorization>();
```

**Verify all dependencies are registered:**
- ? ICommon ? Common
- ? CustomAuthorization

**If missing, add:**
```csharp
builder.Services.AddTransient<ICommon, Common>();
builder.Services.AddScoped<CustomAuthorization>();
```

---

## ?? Step-by-Step Debugging Process

### Step 1: Verify DLLs Are Copied
```bash
cd D:\INTERFACE\Zatca_puplish
dir *.dll
dir lib\*.dll  # Should show Zatca DLLs
```

### Step 2: Test Basic Endpoint (No Auth)
```bash
curl http://your-server/api/ZatcaEInvoice/Get
```

Expected: "Welcome to CoreInterfaceAPI & ZatcaEInvoiceController1"

### Step 3: Check Logs
```bash
cd D:\INTERFACE\Zatca_puplish\LogFile1
type ZatcaEI.txt
type CustomAuthorization.txt
```

### Step 4: Test With Authentication
```bash
curl -X POST http://your-server/api/ZatcaEInvoice/SendInvoiceAsync ^
  -H "Authorization: Basic BASE64_ENCODED_CREDENTIALS" ^
  -H "Content-Type: application/json" ^
  -d @test_invoice.json
```

### Step 5: Check Database Connection
```sql
-- Run on server's SQL Server
USE TIMEDAMMAMRESIDENCE
SELECT * FROM TBL_CUSTOMERS WHERE AUTH_KEY = 'your_username'
SELECT TOP 1 * FROM TBL_INVOICES ORDER BY INV_ID DESC
```

---

## ??? Quick Fix Implementations

### Fix 1: Update .csproj to Copy DLLs
```xml
<ItemGroup>
  <None Include="lib\**\*.*">
    <CopyToOutputDirectory>PreserveNewest</CopyToOutputDirectory>
    <CopyToPublishDirectory>PreserveNewest</CopyToPublishDirectory>
  </None>
</ItemGroup>

<ItemGroup>
  <Reference Include="BouncyCastle.Crypto">
    <HintPath>lib\BouncyCastle.Crypto.dll</HintPath>
    <Private>True</Private>
  </Reference>
  <Reference Include="IKVM.ByteCode">
    <HintPath>lib\IKVM.ByteCode.dll</HintPath>
    <Private>True</Private>
  </Reference>
  <Reference Include="Zatca.EInvoice.SDK">
    <HintPath>lib\Zatca.EInvoice.SDK.dll</HintPath>
    <Private>True</Private>
  </Reference>
  <Reference Include="Zatca.EInvoice.SDK.Contracts">
    <HintPath>lib\Zatca.EInvoice.SDK.Contracts.dll</HintPath>
    <Private>True</Private>
  </Reference>
  <Reference Include="Zatca.EInvoice.SDK.Saxon">
    <HintPath>lib\Zatca.EInvoice.SDK.Saxon.dll</HintPath>
    <Private>True</Private>
  </Reference>
</ItemGroup>
```

### Fix 2: Add Detailed Error Logging to Controller
```csharp
[HttpPost]
[Route("SendInvoiceAsync")]
public async Task<IActionResult> SendInvoiceAsync([FromBody] InvoiceMaster inv)
{
    try
    {
        _common.LogFileErrInv($"=== REQUEST START === {DateTime.Now}", "ZatcaEI");
        _common.LogFileErrInv($"GlobalData.ConnStr: {GlobalData.ConnStr}", "ZatcaEI");
        _common.LogFileErrInv($"GlobalData.CustomerId: {GlobalData.CustomerId}", "ZatcaEI");
        _common.LogFileErrInv($"Invoice ID: {inv?.ID}", "ZatcaEI");
        
        // ... rest of your code
    }
    catch (Exception ex)
    {
        _common.LogFileErrInv($"ERROR: {ex.Message}", "ZatcaEI");
        _common.LogFileErrInv($"STACK: {ex.StackTrace}", "ZatcaEI");
        throw;
    }
}
```

### Fix 3: Add Health Check Endpoint
```csharp
[HttpGet]
[Route("Health")]
public IActionResult Health()
{
    var health = new
    {
        status = "OK",
        timestamp = DateTime.Now,
        connStr = !string.IsNullOrEmpty(GlobalData.ConnStr) ? "Connected" : "Not Set",
        environment = Environment.GetEnvironmentVariable("ASPNETCORE_ENVIRONMENT"),
        dllsLoaded = new[]
        {
            typeof(Zatca.EInvoice.SDK.EInvoiceSigner).Assembly.FullName,
            typeof(Zatca.EInvoice.SDK.Contracts.Models.Result).Assembly.FullName
        }
    };
    return Ok(health);
}
```

---

## ?? Post-Deployment Verification

After applying fixes, verify:

1. ? All DLLs present in publish directory
2. ? `/api/ZatcaEInvoice/Get` returns success
3. ? `/api/ZatcaEInvoice/Health` returns DLL info
4. ? Authentication works with valid credentials
5. ? LogFile1 directory is created and writable
6. ? Database connection works
7. ? TBL_CUSTOMERS and TBL_INVOICES are accessible

---

## ?? Most Likely Root Cause

Based on the setup, the **#1 most likely issue** is:

**DLLs from the `lib` folder are not being copied to the publish directory.**

The other 3 controllers work because they don't depend on these external DLLs.

**Immediate Action:**
1. Check if `D:\INTERFACE\Zatca_puplish\lib\` folder exists and contains all DLLs
2. If not, manually copy the `lib` folder to the publish directory
3. Restart the application/IIS

---

## ?? Support Information

If issues persist after trying all fixes:

1. **Check Application Event Logs:**
   - Windows Event Viewer ? Application Logs
   - Look for .NET Runtime errors

2. **Enable stdout Logging:**
   - Check `D:\INTERFACE\Zatca_puplish\logs\stdout_*.log`

3. **Test Locally:**
   - Run in Release mode locally first
   - Compare local working vs server not working

4. **Compare with Working Controllers:**
   - Check what's different about other 3 controllers
   - Do they use any external DLLs?

---

## ? Success Criteria

You'll know it's working when:
- `GET /api/ZatcaEInvoice/Get` returns welcome message
- `POST /api/ZatcaEInvoice/SendInvoiceAsync` returns invoice response
- TBL_INVOICES table has new records
- No errors in LogFile1 directory

---

**Created:** January 2, 2025  
**Purpose:** Troubleshoot ZatcaEInvoiceController deployment issues
