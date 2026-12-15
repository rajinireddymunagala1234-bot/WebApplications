# ?? RMS Integration - Connection String Pattern

## ? Critical Update: Use Existing Connection String Resolution

### ?? The Pattern

The application has an **existing, working** connection string resolution method:

```csharp
// Existing method in ICommon
_connectionString = await _common.fnGetLocConString(PropertyId, CompanyId);
```

### ?? DO NOT Touch This Logic

**RMS implementation now USES this existing pattern:**
- ? **DO**: Use `_common.fnGetLocConString()` to get connection string
- ? **DON'T**: Build connection strings manually
- ? **DON'T**: Read from `appsettings.json` directly
- ? **DON'T**: Access `_configuration.GetConnectionString()`

---

## ?? Updated RMS Controller

### Constructor with ICommon Dependency

```csharp
public class RMSController : ControllerBase
{
    private readonly RMSAuthService _authService;
    private readonly RMSRoomSearchService _roomSearchService;
    private readonly IConfiguration _configuration;
    private readonly ICommon _common; // ? Added for connection string resolution

    public RMSController(
        RMSAuthService authService,
        RMSRoomSearchService roomSearchService,
        IConfiguration configuration,
        ICommon common) // ? Injected
    {
        _authService = authService;
        _roomSearchService = roomSearchService;
        _configuration = configuration;
        _common = common;
    }
}
```

### Using the Connection String Pattern

```csharp
[HttpPost("RoomSearch")]
public async Task<IActionResult> RoomSearch([FromBody] RMSRoomSearchInputModel input)
{
    // Step 1: Get PropertyId and CompanyId from input
    var companyId = input.CompanyId ?? "DEFAULT";
    var propertyId = input.PropertyId ?? companyId;
    
    // Step 2: Use existing fnGetLocConString method
    // ? This is the ONLY way to get connection string
    var connectionString = await _common.fnGetLocConString(propertyId, companyId);
    
    if (string.IsNullOrWhiteSpace(connectionString))
    {
        return StatusCode(500, new
        {
            success = false,
            message = "Failed to resolve database connection string"
        });
    }

    // Step 3: Use the resolved connection string
    var response = await _roomSearchService.SearchRoomAsync(
        request, 
        connectionString,  // ? Pass the resolved connection string
        companyId);
}
```

---

## ?? Updated Input Models

### Added PropertyId Parameter

```csharp
public class RMSRoomSearchInputModel
{
    public string RMSRoomSearch { get; set; } = string.Empty;
    public string? CompanyId { get; set; }
    public string? PropertyId { get; set; }  // ? Added for connection resolution
}

public class RMSRefreshTokenModel
{
    public string? CompanyId { get; set; }
    public string? PropertyId { get; set; }  // ? Added for connection resolution
}
```

### Example Request

```json
{
  "RMSRoomSearch": "INFR|2001|Sekar|250320|123029|Sravan Pittala|ITMGR-DESKTOP|1|",
  "CompanyId": "WS",
  "PropertyId": "PROP001"  // ? Optional, defaults to CompanyId
}
```

---

## ?? Where Connection String is Used

### 1. RoomSearch Endpoint
```csharp
var connectionString = await _common.fnGetLocConString(propertyId, companyId);
await _roomSearchService.SearchRoomAsync(request, connectionString, companyId);
```

### 2. TokenStatus Endpoint
```csharp
var connectionString = await _common.fnGetLocConString(propertyId, companyId);
var tokenInfo = await GetTokenInfoAsync(connectionString, companyId);
```

### 3. RefreshToken Endpoint
```csharp
var connectionString = await _common.fnGetLocConString(propertyId, companyId);
await _authService.GetValidTokenAsync(connectionString, companyId);
```

### 4. RMSAuthService (Internal)
```csharp
// Receives connectionString as parameter
public async Task<string> GetValidTokenAsync(string connectionString, string companyId)
{
    // Uses the provided connectionString for all database operations
    var tokenInfo = await ReadTokenFromDatabaseAsync(connectionString, companyId);
    // ...
}
```

---

## ?? Connection String Flow

```
User Request
    ?
    ?
RMSController
    ?
    ?? Extract: PropertyId, CompanyId
    ?
    ?
ICommon.fnGetLocConString(PropertyId, CompanyId)
    ?
    ?? Resolves connection string based on:
    ?  • Company configuration
    ?  • Property configuration
    ?  • Database settings
    ?  • Environment settings
    ?
    ?
Resolved Connection String
    ?
    ?? Passed to: RMSAuthService
    ?? Passed to: RMSRoomSearchService
    ?
    ?
Database Operations
    ?
    ?? SELECT TKN FROM INTERFACE_SETTINGS
    ?? UPDATE INTERFACE_SETTINGS SET TKN = @Token
    ?
    ?
Result Returned to User
```

---

## ? Benefits of This Pattern

### 1. **Consistency**
- ? Uses same connection resolution as rest of application
- ? No duplicate logic
- ? Centralized configuration

### 2. **Flexibility**
- ? Supports multi-tenant scenarios
- ? Different connections per property/company
- ? Environment-specific settings

### 3. **Maintainability**
- ? Single point of change for connection logic
- ? No hardcoded connection strings
- ? Easy to test

### 4. **Security**
- ? Connection strings not exposed in code
- ? Centralized security policies
- ? Encrypted storage support

---

## ?? Testing with Different PropertyIds

### Test 1: Default PropertyId
```bash
POST /api/RMS/RoomSearch
{
  "RMSRoomSearch": "INFR|2001|Test|100125|120000|User|PC|1|",
  "CompanyId": "WS"
  # PropertyId defaults to "WS"
}
```

### Test 2: Specific PropertyId
```bash
POST /api/RMS/RoomSearch
{
  "RMSRoomSearch": "INFR|2001|Test|100125|120000|User|PC|1|",
  "CompanyId": "WS",
  "PropertyId": "PROP001"  # Specific property
}
```

### Test 3: Token Status
```bash
GET /api/RMS/TokenStatus?companyId=WS&propertyId=PROP001
```

---

## ?? What Changed

### Before (Direct Configuration Access)
```csharp
// ? OLD - Direct access
var connectionString = _configuration.GetConnectionString("DefaultConnection");
```

### After (Using Existing Pattern)
```csharp
// ? NEW - Use existing resolution
var connectionString = await _common.fnGetLocConString(propertyId, companyId);
```

---

## ?? Implementation Checklist

- [x] Added `ICommon` dependency to RMSController
- [x] Updated RoomSearch to use `fnGetLocConString`
- [x] Updated TokenStatus to use `fnGetLocConString`
- [x] Updated RefreshToken to use `fnGetLocConString`
- [x] Added PropertyId to input models
- [x] Removed direct configuration access
- [x] Build successful

---

## ?? Key Takeaways

### For RMS Implementation:
1. ? **Always** use `_common.fnGetLocConString()` for connection strings
2. ? **Never** build connection strings manually
3. ? **Never** read from `appsettings.json` directly
4. ? **Pass** PropertyId and CompanyId from request
5. ? **Default** PropertyId to CompanyId if not provided

### For Token Management:
- ? Connection string is **parameter** to RMSAuthService
- ? Token stored in INTERFACE_SETTINGS (single row)
- ? Token read/write using provided connection string
- ? No connection string logic inside RMSAuthService

### For Database Operations:
- ? All queries use the **resolved** connection string
- ? No WHERE clauses (single row table)
- ? Simple UPDATE/SELECT statements
- ? Thread-safe token management

---

## ?? Deployment Notes

### No Configuration Changes Needed
- ? Uses existing connection string resolution
- ? No new appsettings entries required
- ? Works with existing database configuration
- ? Compatible with multi-tenant setup

### Database Requirements
- ? INTERFACE_SETTINGS table exists (single row)
- ? EXPIRY_DT column added (by setup script)
- ? RMS credentials configured in single row
- ? Connection string resolved via `fnGetLocConString`

---

## ?? Quick Reference

### Get Connection String
```csharp
var connectionString = await _common.fnGetLocConString(propertyId, companyId);
```

### Use Connection String in RMS Service
```csharp
var token = await _authService.GetValidTokenAsync(connectionString, companyId);
```

### Query Database with Connection String
```csharp
using var connection = new SqlConnection(connectionString);
await connection.OpenAsync();
// Execute queries...
```

---

## ? Status

**Build:** ? Successful  
**Pattern:** ? Implemented  
**Integration:** ? Complete  
**Testing:** ? Ready  

---

**Updated:** January 10, 2025  
**Version:** 3.0 (Connection String Pattern)  
**Status:** ? Production Ready

---

**Key Message:**
?? **RMS now uses the same connection string pattern as the rest of the application. No custom connection logic, just reusing what works!**
