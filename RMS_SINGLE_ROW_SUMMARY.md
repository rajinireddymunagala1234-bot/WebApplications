# ?? RMS Integration - Final Update (Single Row)

## ? Critical Change Applied

### Updated Requirement
- ? **INTERFACE_SETTINGS table contains exactly ONE row**
- ? **NO INSERT operations**
- ? **NO WHERE clauses in queries**
- ? **Only UPDATE the existing single row**

---

## ?? Changes Made

### 1. **RMSAuthService.cs** - Simplified Queries

#### Before (Multi-row logic with WHERE):
```sql
SELECT TKN, EXPIRY_DT, P_CM_ID, INT_TYPE 
FROM INTERFACE_SETTINGS 
WHERE P_CM_ID = @CompanyId AND INT_TYPE = 'RMS'

UPDATE INTERFACE_SETTINGS 
SET TKN = @Token, EXPIRY_DT = @ExpiryDate, U_DT = @UpdateDate 
WHERE P_CM_ID = @CompanyId AND INT_TYPE = 'RMS'
```

#### After (Single-row logic, no WHERE):
```sql
SELECT TKN, EXPIRY_DT FROM INTERFACE_SETTINGS

UPDATE INTERFACE_SETTINGS 
SET TKN = @Token, EXPIRY_DT = @ExpiryDate, U_DT = @UpdateDate
```

### 2. **RMSController.cs** - Simplified Query

#### Before:
```sql
SELECT TKN, EXPIRY_DT, P_CM_ID, INT_TYPE 
FROM INTERFACE_SETTINGS 
WHERE P_CM_ID = @CompanyId AND INT_TYPE = 'RMS'
```

#### After:
```sql
SELECT TKN, EXPIRY_DT FROM INTERFACE_SETTINGS
```

### 3. **Updated Methods**

| Method | File | Change |
|--------|------|--------|
| `ReadTokenFromDatabaseAsync` | RMSAuthService.cs | Removed WHERE clause |
| `UpdateTokenInDatabaseAsync` | RMSAuthService.cs | Removed WHERE clause |
| `GetRMSCredentialsAsync` | RMSAuthService.cs | Removed WHERE clause |
| `GetTokenInfoAsync` | RMSController.cs | Removed WHERE clause |

---

## ??? Database Structure

### INTERFACE_SETTINGS Table
```
Contains: EXACTLY ONE ROW
```

| Column | Purpose | Updated By |
|--------|---------|------------|
| `APP_ID` | Agent ID (1243) | Manual/Config |
| `APP_SEC_KEY` | Agent Password | Manual/Config |
| `CENTER_ID` | Client ID (11281) | Manual/Config |
| `CHANNEL_CODE` | Client Password | Manual/Config |
| `VEND_TYPE` | TRAIN/PROD | Manual/Config |
| `TKN` | **RMS Token** | **API (auto)** |
| `EXPIRY_DT` | **Token Expiry** | **API (auto)** |
| `U_DT` | Last Update | API (auto) |

---

## ?? Token Flow (Simplified)

```
???????????????????????????????????????
? API Call                            ?
???????????????????????????????????????
                 ?
                 ?
???????????????????????????????????????
? SELECT TKN FROM INTERFACE_SETTINGS  ?
? (Read from single row)              ?
???????????????????????????????????????
                 ?
                 ?
         ?????????????????
         ? Token Valid?  ?
         ?????????????????
                 ?
        ???????????????????
        ? YES             ? NO
        ?                 ?
????????????????  ????????????????????????
? Use Token    ?  ? Call RMS Auth API    ?
????????????????  ????????????????????????
                              ?
                              ?
                   ????????????????????????
                   ? Parse Response       ?
                   ? token + expiryDate   ?
                   ????????????????????????
                              ?
                              ?
                   ????????????????????????
                   ? UPDATE                ?
                   ? INTERFACE_SETTINGS   ?
                   ? SET TKN = @Token     ?
                   ? (Updates single row) ?
                   ????????????????????????
                              ?
                              ?
                   ????????????????????????
                   ? Re-read TKN          ?
                   ? SELECT TKN FROM...   ?
                   ????????????????????????
                              ?
                              ?
                   ????????????????????????
                   ? Use Token from DB    ?
                   ????????????????????????
```

---

## ?? Database Setup

### New Setup Script
**File:** `RMS_DATABASE_SETUP_SIMPLE.sql`

**What it does:**
1. ? Verifies INTERFACE_SETTINGS exists
2. ? Adds EXPIRY_DT column (if missing)
3. ? Verifies exactly one row exists
4. ? **UPDATES** existing row with RMS credentials
5. ? No INSERT operations
6. ? No DELETE operations

### To Run:
```sql
-- Execute RMS_DATABASE_SETUP_SIMPLE.sql in SQL Server Management Studio
```

### Manual Update (if needed):
```sql
-- Update RMS credentials in the single row
UPDATE INTERFACE_SETTINGS 
SET 
    APP_ID = '1243',              -- AgentId
    APP_SEC_KEY = 'reh!td7wDgm',  -- AgentPassword
    CENTER_ID = '11281',           -- ClientId
    CHANNEL_CODE = '6k!Dp$N4',     -- ClientPassword
    VEND_TYPE = 'TRAIN',           -- Training database
    TKN = NULL,                    -- Will be generated
    EXPIRY_DT = NULL;              -- Will be set
```

---

## ? Validation Tests

### Test 1: Read Token
```sql
-- Should return exactly one row
SELECT TKN, EXPIRY_DT FROM INTERFACE_SETTINGS;
```

**Expected Result:**
- One row with TKN and EXPIRY_DT values

### Test 2: Update Token
```sql
-- Should update exactly one row
UPDATE INTERFACE_SETTINGS SET TKN = 'test_token', EXPIRY_DT = GETDATE();

-- Verify
SELECT TKN, EXPIRY_DT FROM INTERFACE_SETTINGS;
```

**Expected Result:**
- TKN = 'test_token'
- EXPIRY_DT = current date/time

### Test 3: API Token Generation
```bash
# Call room search API
POST /api/RMS/RoomSearch
Body: {
  "RMSRoomSearch": "INFR|2001|Test|100125|120000|User|PC|1|",
  "CompanyId": "WS"
}

# Then check database
SELECT TKN, EXPIRY_DT FROM INTERFACE_SETTINGS;
```

**Expected Result:**
- TKN contains JWT token from RMS
- EXPIRY_DT contains expiry date from RMS

---

## ?? Key Differences

### Old Implementation (Multi-row)
```csharp
// Query with WHERE clause
var query = @"
    SELECT TKN, EXPIRY_DT 
    FROM INTERFACE_SETTINGS 
    WHERE P_CM_ID = @CompanyId AND INT_TYPE = 'RMS'";

command.Parameters.AddWithValue("@CompanyId", companyId);
```

### New Implementation (Single-row)
```csharp
// Query without WHERE clause
var query = "SELECT TKN, EXPIRY_DT FROM INTERFACE_SETTINGS";

// No parameters needed
```

---

## ?? Important Notes

### DO ?
- ? Read token: `SELECT TKN FROM INTERFACE_SETTINGS`
- ? Update token: `UPDATE INTERFACE_SETTINGS SET TKN = @Token`
- ? Always re-read after update
- ? Use token from database only

### DON'T ?
- ? Use WHERE clauses in queries
- ? Filter by P_CM_ID or INT_TYPE
- ? INSERT new rows
- ? DELETE rows
- ? Store token in memory/cache
- ? Use companyId parameter for filtering

---

## ?? Updated Files Summary

| File | Status | Key Changes |
|------|--------|-------------|
| `RMSAuthService.cs` | ? Updated | Removed all WHERE clauses |
| `RMSController.cs` | ? Updated | Simplified GetTokenInfoAsync |
| `RMS_DATABASE_SETUP_SIMPLE.sql` | ? New | Single-row setup script |
| `RMS_SINGLE_ROW_SUMMARY.md` | ? New | This document |

---

## ?? Testing Checklist

- [ ] Run `RMS_DATABASE_SETUP_SIMPLE.sql`
- [ ] Verify EXPIRY_DT column exists
- [ ] Verify exactly one row in INTERFACE_SETTINGS
- [ ] Clear token: `UPDATE INTERFACE_SETTINGS SET TKN = NULL`
- [ ] Call API: `POST /api/RMS/RoomSearch`
- [ ] Verify token generated: `SELECT TKN FROM INTERFACE_SETTINGS`
- [ ] Call API again (should reuse token)
- [ ] Force expiry: `UPDATE INTERFACE_SETTINGS SET EXPIRY_DT = DATEADD(HOUR, -1, GETDATE())`
- [ ] Call API again (should generate new token)

---

## ?? Critical Rules (Unchanged)

1. ? Token stored ONLY in `INTERFACE_SETTINGS.TKN`
2. ? Token NEVER in memory/cache/static variables
3. ? After UPDATE, always re-read from database
4. ? Use ONLY token read from database
5. ? Compare expiry with `EXPIRY_DT` column
6. ? RMS Auth URL: `https://restapi8.rmscloud.com/authToken`
7. ? Exact payload format maintained

---

## ?? Migration from Previous Version

### If you used the old multi-row setup:

1. **No migration needed** - Code now works with single row
2. Old queries with WHERE clauses are replaced
3. All functionality remains the same
4. Token flow unchanged

### Steps:
```sql
-- 1. Verify your table has one row
SELECT COUNT(*) FROM INTERFACE_SETTINGS;
-- Should return: 1

-- 2. Run new setup script
-- Execute: RMS_DATABASE_SETUP_SIMPLE.sql

-- 3. Restart application
-- 4. Test API
```

---

## ? Build Status

```
? Build: SUCCESSFUL
? Errors: 0
? Warnings: 0
? Hot Reload: Available
```

---

## ?? Quick Commands

### View Current Token
```sql
SELECT 
    TKN as Token,
    EXPIRY_DT as ExpiryDate,
    CASE 
        WHEN TKN IS NULL THEN 'No Token'
        WHEN EXPIRY_DT IS NULL THEN 'No Expiry'
        WHEN EXPIRY_DT < GETDATE() THEN 'Expired'
        ELSE 'Valid'
    END as Status
FROM INTERFACE_SETTINGS;
```

### Clear Token (Force Regeneration)
```sql
UPDATE INTERFACE_SETTINGS 
SET TKN = NULL, EXPIRY_DT = NULL;
```

### Test Token Status via API
```bash
curl -X GET "https://localhost:5002/api/RMS/TokenStatus?companyId=WS"
```

---

**Status:** ? **COMPLETE - SINGLE ROW IMPLEMENTATION**

**Date:** January 10, 2025

**Version:** 2.0 (Simplified)

---

**Next Steps:**
1. Run `RMS_DATABASE_SETUP_SIMPLE.sql`
2. Restart application
3. Test token generation
4. Verify single-row queries work correctly

**All requirements met:**
- ? INTERFACE_SETTINGS has exactly one row
- ? No INSERT operations
- ? No WHERE clauses
- ? Only UPDATE existing row
- ? Token from database only
- ? All other logic unchanged
