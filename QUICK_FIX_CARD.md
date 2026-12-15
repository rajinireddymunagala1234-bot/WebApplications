# ?? ZatcaEInvoiceController - Quick Fix Reference Card

## ?? **ROOT CAUSE**
**ZATCA SDK DLLs not copied to publish directory**

---

## ? **IMMEDIATE FIX**

### Option 1: Republish (Recommended)
```bash
dotnet clean
dotnet build --configuration Release
dotnet publish --configuration Release --output D:\INTERFACE\Zatca_puplish
```

### Option 2: Manual Copy (Quick)
```bash
xcopy /E /I /Y "D:\INTERFACE\coreinterfaceapi\CoreInterfaceAPI\lib" "D:\INTERFACE\Zatca_puplish\lib"
```

### Option 3: Copy to Root
```bash
copy "D:\INTERFACE\coreinterfaceapi\CoreInterfaceAPI\lib\*.dll" "D:\INTERFACE\Zatca_puplish\"
```

---

## ?? **QUICK TESTS**

### 1. Check DLLs
```powershell
dir D:\INTERFACE\Zatca_puplish\lib\*.dll
```
**Must see:** 5 DLLs (Zatca.EInvoice.SDK.dll, etc.)

### 2. Test Basic Endpoint
```bash
curl http://your-server/api/ZatcaEInvoice/Get
```
**Expected:** "Welcome to CoreInterfaceAPI & ZatcaEInvoiceController1"

### 3. Test Health Endpoint
```bash
curl http://your-server/api/ZatcaEInvoice/Health
```
**Expected:** JSON with "status": "OK" and DLL versions

### 4. Check Logs
```powershell
Get-Content "D:\INTERFACE\Zatca_puplish\LogFile1\ZatcaEI.txt" -Tail 10
```

---

## ?? **DIAGNOSTIC SCRIPT**

```powershell
.\diagnose_zatca.ps1
```
**What it does:**
- ? Checks all DLLs present
- ? Verifies configuration
- ? Tests endpoints
- ? Shows logs
- ? Provides color-coded status

---

## ?? **REQUIRED DLLs**

Must exist in: `D:\INTERFACE\Zatca_puplish\lib\`

1. ? Zatca.EInvoice.SDK.dll
2. ? Zatca.EInvoice.SDK.Contracts.dll
3. ? Zatca.EInvoice.SDK.Saxon.dll
4. ? BouncyCastle.Crypto.dll
5. ? IKVM.ByteCode.dll

---

## ?? **COMMON ERRORS & FIXES**

| Error | Fix |
|-------|-----|
| FileNotFoundException: Zatca... | Copy lib folder |
| 401 Unauthorized | Check TBL_CUSTOMERS AUTH_KEY/PWD |
| GlobalData.ConnStr null | Check appsettings.json |
| Cannot open database | Verify SQL connection string |
| Controller not found | Check controller is included in build |

---

## ?? **SUCCESS CRITERIA**

All these should work:
- ? GET /api/ZatcaEInvoice/Get ? Welcome message
- ? GET /api/ZatcaEInvoice/Health ? OK with DLL versions
- ? POST /api/ZatcaEInvoice/SendInvoiceAsync ? Process invoice
- ? Logs created in LogFile1 directory
- ? Records saved in TBL_INVOICES

---

## ?? **IF STILL NOT WORKING**

1. Run: `.\diagnose_zatca.ps1`
2. Check: `D:\INTERFACE\Zatca_puplish\LogFile1\ZatcaEI.txt`
3. Verify: .NET 8 Runtime installed
4. Test: Locally in Release mode first
5. Compare: Other controllers vs ZatcaEInvoice

---

## ?? **ONE-LINER FIX**

```powershell
# Clean, build, publish, copy DLLs, and test
cd D:\INTERFACE\coreinterfaceapi && dotnet clean && dotnet publish -c Release -o D:\INTERFACE\Zatca_puplish && xcopy /E /I /Y CoreInterfaceAPI\lib D:\INTERFACE\Zatca_puplish\lib && curl http://localhost:5000/api/ZatcaEInvoice/Health
```

---

## ?? **DOCUMENTATION FILES**

- `ZATCA_DEPLOYMENT_SOLUTION.md` - Complete guide
- `DEPLOYMENT_CHECKLIST_ZATCA.md` - 10 issues & solutions
- `diagnose_zatca.ps1` - Diagnostic script
- This file - Quick reference

---

**Last Updated:** January 2, 2025  
**Build Status:** ? Successful  
**Ready:** Yes  

---

## ?? **WHY OTHER CONTROLLERS WORK**

| Controller | External DLLs | Works? |
|------------|---------------|--------|
| PaymentGateway | ? No | ? Yes |
| OtherInterface | ? No | ? Yes |
| Invoice | ? No | ? Yes |
| **ZatcaEInvoice** | **? Yes (5 DLLs)** | **? No** |

**Reason:** Only ZatcaEInvoice uses external DLLs that need copying.

---

**Print this card and keep it handy! ??**
