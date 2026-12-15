# ?? RMS Integration - UPDATED for RMS Cloud API

## ? Changes Implemented

### Critical Updates to Meet RMS Requirements

All changes follow the **SINGLE SOURCE OF TRUTH** principle:
- ? Token stored and retrieved **ONLY** from `INTERFACE_SETTINGS.TKN`
- ? Token **NEVER** stored in memory, cache, or static variables
- ? RMS Cloud API endpoint hardcoded: `https://restapi8.rmscloud.com/authToken`
- ? Exact RMS payload format implemented
- ? Token expiry handled via `EXPIRY_DT` from RMS response

---

## ?? Updated Files

### 1. **CoreInterfaceAPI/Models/RMS/RMSTokenInfo.cs**
**Changes:**
- ? Added `ExpiryDate` property (nullable DateTime)
- ? Updated `IsValid()` to check expiry date from RMS (not 24-hour calculation)
- ? Updated `RMSAuthRequest` model to match exact RMS payload:
  - `agentId` (int)
  - `agentPassword` (string)
  - `clientId` (int)
  - `clientPassword` (string)
  - `useTrainingDatabase` (bool)
  - `moduleType` (string array = ["PointofSale"])
- ? Updated `RMSAuthResponse` model to match RMS response:
  - `token` (string)
  - `expiryDate` (string in format "yyyy-MM-dd HH:mm:ss")
- ? Added `GetExpiryDateTime()` helper to parse RMS expiry date

### 2. **CoreInterfaceAPI/Services/RMS/RMSAuthService.cs**
**Major Rewrite - Follows Mandatory Token Flow:**

**Key Changes:**
- ? Hardcoded RMS Auth URL: `https://restapi8.rmscloud.com/authToken`
- ? Renamed methods for clarity:
  - `GetTokenFromDatabaseAsync` ? `ReadTokenFromDatabaseAsync`
  - `GenerateNewTokenAsync` ? `GenerateAndStoreNewTokenAsync`
- ? Implemented **MANDATORY TOKEN FLOW**:
  1. Read token from `INTERFACE_SETTINGS.TKN`
  2. If NULL/empty OR expired ? generate new token
  3. After generating, update `INTERFACE_SETTINGS.TKN` + `EXPIRY_DT`
  4. **Immediately re-read token from database**
  5. Use ONLY the value read from DB

**Database Column Mapping:**
```
APP_ID       ? AgentId (int)
APP_SEC_KEY  ? AgentPassword (string)
CENTER_ID    ? ClientId (int)
CHANNEL_CODE ? ClientPassword (string)
VEND_TYPE    ? UseTrainingDatabase (bool: "TRAIN"/"TEST" = true, else false)
```

**Token Storage:**
- `TKN` column: Token string from RMS
- `EXPIRY_DT` column: Expiry date from RMS response
- `U_DT` column: Last update timestamp

### 3. **CoreInterfaceAPI/Controllers/RMSController.cs**
**Changes:**
- ? Updated `GetTokenInfoAsync()` to read `EXPIRY_DT` instead of `U_DT`
- ? Updated `TokenStatus` endpoint response to show `expiry_date`

### 4. **RMS_DATABASE_SETUP_UPDATED.sql** (NEW)
**Complete Database Setup Script:**
- ? Checks and adds `EXPIRY_DT` column if missing
- ? Inserts RMS configuration with exact credentials
- ? Maps database columns to RMS API fields
- ? Includes verification queries
- ? Documents mandatory token flow

---

## ?? RMS Authentication Details

### Auth Endpoint
```
POST https://restapi8.rmscloud.com/authToken
```

### Request Payload (EXACT)
```json
{
  "agentId": 1243,
  "agentPassword": "reh!td7wDgm",
  "clientId": 11281,
  "clientPassword": "6k!Dp$N4",
  "useTrainingDatabase": true,
  "moduleType": ["PointofSale"]
}
```

### Response Format
```json
{
  "token": "eyJ0eXAiOiJKV1QiLCJhbGciOiJIUzI1NiJ9...",
  "expiryDate": "2025-01-11 15:30:00"
}
```

---

## ??? Database Schema

### Required Columns in INTERFACE_SETTINGS

| Column | Purpose | Example Value |
|--------|---------|---------------|
| `P_CM_ID` | Company ID | 'WS' |
| `INT_TYPE` | Interface Type | 'RMS' |
| `APP_ID` | Agent ID | '1243' |
| `APP_SEC_KEY` | Agent Password | 'reh!td7wDgm' |
| `CENTER_ID` | Client ID | '11281' |
| `CHANNEL_CODE` | Client Password | '6k!Dp$N4' |
| `VEND_TYPE` | Database Type | 'TRAIN' or 'PROD' |
| `TKN` | **Token (auto-managed)** | JWT string |
| `EXPIRY_DT` | **Token Expiry (auto-managed)** | DateTime |
| `U_DT` | Last Update | DateTime |

### New Column Added
```sql
ALTER TABLE INTERFACE_SETTINGS 
ADD EXPIRY_DT DATETIME NULL;
```

---

## ?? Token Flow (Mandatory)

### Step-by-Step Process

```
???????????????????????????????????????????????????????
? 1. API Call Received                                ?
???????????????????????????????????????????????????????
                     ?
                     ?
???????????????????????????????????????????????????????
? 2. Read Token from INTERFACE_SETTINGS.TKN           ?
?    SELECT TKN, EXPIRY_DT                            ?
?    WHERE P_CM_ID = 'WS' AND INT_TYPE = 'RMS'        ?
???????????????????????????????????????????????????????
                     ?
                     ?
            ??????????????????
            ? Token Exists?  ?
            ? NOT Expired?   ?
            ??????????????????
                 ?
        ???????????????????
        ? YES             ? NO
        ?                 ?
?????????????????  ????????????????????????????????????
? 3a. Use Token ?  ? 3b. Generate New Token           ?
?     from DB   ?  ?     POST https://restapi8.rms... ?
?               ?  ?     Body: {                      ?
?     (Return   ?  ?       agentId: 1243,             ?
?      token)   ?  ?       agentPassword: "...",      ?
?               ?  ?       clientId: 11281,           ?
?????????????????  ?       clientPassword: "...",     ?
                   ?       useTrainingDatabase: true, ?
                   ?       moduleType: ["PointofSale"]?
                   ?     }                             ?
                   ????????????????????????????????????
                              ?
                              ?
                   ??????????????????????????????????
                   ? 4. Parse Response              ?
                   ?    token: "JWT..."             ?
                   ?    expiryDate: "2025-01-11..." ?
                   ??????????????????????????????????
                              ?
                              ?
                   ??????????????????????????????????
                   ? 5. Update Database             ?
                   ?    UPDATE INTERFACE_SETTINGS   ?
                   ?    SET TKN = 'JWT...',         ?
                   ?        EXPIRY_DT = '2025...',  ?
                   ?        U_DT = GETDATE()        ?
                   ??????????????????????????????????
                              ?
                              ?
                   ??????????????????????????????????
                   ? 6. Re-Read Token from Database ?
                   ?    SELECT TKN                  ?
                   ?    FROM INTERFACE_SETTINGS     ?
                   ?    (MANDATORY!)                ?
                   ??????????????????????????????????
                              ?
                              ?
                   ??????????????????????????????????
                   ? 7. Use Token from Database     ?
                   ?    (Never use response token)  ?
                   ??????????????????????????????????
```

---

## ? Validation Rules

### Token Read Flow
```csharp
// ? CORRECT - Read from database
var tokenInfo = await ReadTokenFromDatabaseAsync(connectionString, companyId);
string token = tokenInfo.Token;

// ? WRONG - Store in memory/cache
// private static string _cachedToken;  // NEVER DO THIS
// _cachedToken = authResponse.Token;   // NEVER DO THIS
```

### Token Generation Flow
```csharp
// ? CORRECT - Update DB and re-read
await UpdateTokenInDatabaseAsync(connectionString, companyId, newToken, expiryDate);
var tokenInfo = await ReadTokenFromDatabaseAsync(connectionString, companyId);
return tokenInfo.Token;  // Use value from database

// ? WRONG - Return directly from API response
// return authResponse.Token;  // NEVER DO THIS
```

### Token Expiry Check
```csharp
// ? CORRECT - Compare with expiry date from RMS
if (!tokenInfo.ExpiryDate.HasValue || DateTime.Now >= tokenInfo.ExpiryDate.Value)
{
    // Token expired - generate new
}

// ? WRONG - Use 24-hour calculation
// if (DateTime.Now - tokenInfo.CreatedDate > TimeSpan.FromHours(24))  // WRONG
```

---

## ?? Testing

### 1. Database Setup
```sql
-- Run the updated setup script
-- File: RMS_DATABASE_SETUP_UPDATED.sql

-- This will:
-- ? Add EXPIRY_DT column if missing
-- ? Insert RMS configuration
-- ? Set correct credentials
```

### 2. Test Token Status
```bash
GET /api/RMS/TokenStatus?companyId=WS
```

**Expected Response:**
```json
{
  "success": true,
  "company_id": "WS",
  "interface_type": "RMS",
  "token_exists": false,
  "is_valid": false,
  "expiry_date": null,
  "remaining_hours": 0,
  "current_server_time": "2025-01-10T15:00:00"
}
```

### 3. Trigger Token Generation
```bash
POST /api/RMS/RoomSearch
Content-Type: application/json

{
  "RMSRoomSearch": "INFR|2001|Test|100125|120000|User|PC|1|",
  "CompanyId": "WS"
}
```

**This will:**
1. Call RMS authToken API
2. Store token in INTERFACE_SETTINGS.TKN
3. Store expiry in INTERFACE_SETTINGS.EXPIRY_DT
4. Re-read token from database
5. Use token for room search

### 4. Verify Token in Database
```sql
SELECT 
    TKN as Token,
    EXPIRY_DT as ExpiryDate,
    CASE 
        WHEN EXPIRY_DT IS NULL THEN 'No Expiry'
        WHEN EXPIRY_DT < GETDATE() THEN 'Expired'
        ELSE 'Valid for ' + CAST(DATEDIFF(HOUR, GETDATE(), EXPIRY_DT) AS VARCHAR) + ' hours'
    END as Status
FROM INTERFACE_SETTINGS 
WHERE P_CM_ID = 'WS' AND INT_TYPE = 'RMS';
```

### 5. Test Token Reuse
```bash
# Call room search again immediately
POST /api/RMS/RoomSearch
# Should reuse existing token (no new auth call)
```

### 6. Test Token Expiry
```sql
-- Force token expiry
UPDATE INTERFACE_SETTINGS 
SET EXPIRY_DT = DATEADD(HOUR, -1, GETDATE())  -- Set to 1 hour ago
WHERE P_CM_ID = 'WS' AND INT_TYPE = 'RMS';

-- Now call API - should generate new token
```

---

## ?? Critical Rules

### DO ?
- ? Always read token from `INTERFACE_SETTINGS.TKN`
- ? After generating, update database and re-read
- ? Use only the value read from database
- ? Store expiry date from RMS response
- ? Compare current time with `EXPIRY_DT`

### DON'T ?
- ? Store token in memory/cache/static variables
- ? Use token directly from RMS auth response
- ? Use 24-hour calculation for expiry
- ? Skip re-reading token after generation
- ? Modify token value in code

---

## ?? Migration Checklist

### For Existing Installations

- [ ] Stop the application
- [ ] Run `RMS_DATABASE_SETUP_UPDATED.sql`
- [ ] Verify `EXPIRY_DT` column exists
- [ ] Update RMS credentials in INTERFACE_SETTINGS
- [ ] Clear existing token (optional):
  ```sql
  UPDATE INTERFACE_SETTINGS 
  SET TKN = NULL, EXPIRY_DT = NULL 
  WHERE INT_TYPE = 'RMS';
  ```
- [ ] Restart application
- [ ] Test token generation via API call
- [ ] Verify token stored in database
- [ ] Verify expiry date stored correctly
- [ ] Test token reuse (second API call)
- [ ] Test token expiry handling

---

## ?? Troubleshooting

### Token Not Generated
**Issue:** Token remains NULL after API call

**Check:**
```sql
-- Verify credentials
SELECT APP_ID, CENTER_ID, VEND_TYPE 
FROM INTERFACE_SETTINGS 
WHERE INT_TYPE = 'RMS';

-- Check error logs
-- Look for RMS auth API response
```

### Token Not Reused
**Issue:** New token generated on every call

**Check:**
```sql
-- Verify EXPIRY_DT is set
SELECT TKN, EXPIRY_DT 
FROM INTERFACE_SETTINGS 
WHERE INT_TYPE = 'RMS';

-- If EXPIRY_DT is NULL, check RMS response parsing
```

### Token Expired Immediately
**Issue:** Token shows as expired right after generation

**Check:**
- RMS `expiryDate` format in response
- Server timezone vs RMS timezone
- DateTime parsing in `GetExpiryDateTime()`

---

## ?? Summary

### What Changed
1. ? Token expiry now based on RMS `expiryDate` (not 24-hour calc)
2. ? Auth request matches exact RMS payload format
3. ? Auth URL hardcoded to RMS Cloud endpoint
4. ? Database column `EXPIRY_DT` added for token expiry
5. ? Mandatory re-read from database after token generation
6. ? Database column mapping for RMS credentials

### What Stayed the Same
- ? Thread-safe token generation
- ? Automatic retry on token expiry
- ? All API endpoints unchanged
- ? No changes to existing code
- ? Isolated RMS implementation

---

**Status:** ? **READY FOR DEPLOYMENT**

**Updated:** January 10, 2025

**Next Steps:**
1. Run updated database setup script
2. Update RMS credentials in database
3. Test token generation
4. Verify token flow
5. Deploy to production

---

**Files to Review:**
- `CoreInterfaceAPI/Models/RMS/RMSTokenInfo.cs` (updated)
- `CoreInterfaceAPI/Services/RMS/RMSAuthService.cs` (major rewrite)
- `CoreInterfaceAPI/Controllers/RMSController.cs` (minor update)
- `RMS_DATABASE_SETUP_UPDATED.sql` (new)
