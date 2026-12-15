# ?? RMS Integration - Updated Quick Test Card

## ? Quick Start (3 Steps)

### Step 1: Database Setup (2 minutes)
```sql
-- Run this script:
-- File: RMS_DATABASE_SETUP_UPDATED.sql

-- Or manually:
-- 1. Add EXPIRY_DT column
ALTER TABLE INTERFACE_SETTINGS ADD EXPIRY_DT DATETIME NULL;

-- 2. Insert/Update RMS config
UPDATE INTERFACE_SETTINGS 
SET 
    APP_ID = '1243',              -- AgentId
    APP_SEC_KEY = 'reh!td7wDgm',  -- AgentPassword
    CENTER_ID = '11281',           -- ClientId
    CHANNEL_CODE = '6k!Dp$N4',     -- ClientPassword
    VEND_TYPE = 'TRAIN',           -- Training database
    TKN = NULL,                    -- Will be auto-generated
    EXPIRY_DT = NULL               -- Will be auto-set
WHERE P_CM_ID = 'WS' AND INT_TYPE = 'RMS';
```

### Step 2: Start Application
```bash
cd CoreInterfaceAPI
dotnet run
```

### Step 3: Test
```bash
# Test token generation
curl -X POST "https://localhost:5002/api/RMS/RoomSearch" \
  -H "Content-Type: application/json" \
  -d '{
    "RMSRoomSearch": "INFR|2001|Test|100125|120000|User|PC|1|",
    "CompanyId": "WS"
  }'
```

---

## ?? Verify Token Flow

### Check Token Status
```bash
curl -X GET "https://localhost:5002/api/RMS/TokenStatus?companyId=WS"
```

**Expected Response:**
```json
{
  "success": true,
  "token_exists": true,
  "is_valid": true,
  "expiry_date": "2025-01-11T15:30:00",
  "remaining_hours": 23.5,
  "current_server_time": "2025-01-10T16:00:00"
}
```

### Check Database
```sql
SELECT 
    TKN as Token,
    EXPIRY_DT as ExpiryDate,
    U_DT as LastUpdated,
    CASE 
        WHEN EXPIRY_DT < GETDATE() THEN 'Expired'
        ELSE 'Valid'
    END as Status
FROM INTERFACE_SETTINGS 
WHERE P_CM_ID = 'WS' AND INT_TYPE = 'RMS';
```

---

## ? Critical Validation Tests

### Test 1: Token Generation (First Call)
```bash
# Clear existing token
UPDATE INTERFACE_SETTINGS SET TKN = NULL, EXPIRY_DT = NULL WHERE INT_TYPE = 'RMS';

# Call API
POST /api/RMS/RoomSearch

# Expected: 
# ? New token generated
# ? Stored in INTERFACE_SETTINGS.TKN
# ? EXPIRY_DT set from RMS response
```

### Test 2: Token Reuse (Second Call)
```bash
# Call API again immediately
POST /api/RMS/RoomSearch

# Expected:
# ? Same token used (no new auth call)
# ? TKN unchanged in database
# ? EXPIRY_DT unchanged
```

### Test 3: Token Expiry Handling
```sql
-- Force token expiry
UPDATE INTERFACE_SETTINGS 
SET EXPIRY_DT = DATEADD(HOUR, -1, GETDATE())
WHERE INT_TYPE = 'RMS';

-- Call API
POST /api/RMS/RoomSearch

-- Expected:
-- ? New token generated
-- ? New EXPIRY_DT set
-- ? Old token replaced
```

### Test 4: Token Read from Database
```
1. Generate token via API
2. Check TKN value in database
3. Call API again
4. Verify exact same TKN value used
5. Token NEVER changed in memory
```

---

## ?? RMS Auth API Details

### Endpoint
```
POST https://restapi8.rmscloud.com/authToken
```

### Request (EXACT)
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

### Response
```json
{
  "token": "eyJ0eXAiOiJKV1QiLCJhbGc...",
  "expiryDate": "2025-01-11 15:30:00"
}
```

---

## ?? Database Column Mapping

| Database Column | RMS Field | Example Value |
|----------------|-----------|---------------|
| `APP_ID` | agentId | 1243 |
| `APP_SEC_KEY` | agentPassword | reh!td7wDgm |
| `CENTER_ID` | clientId | 11281 |
| `CHANNEL_CODE` | clientPassword | 6k!Dp$N4 |
| `VEND_TYPE` | useTrainingDatabase | TRAIN=true, PROD=false |
| `TKN` | token (stored) | JWT string |
| `EXPIRY_DT` | expiryDate (parsed) | DateTime |

---

## ?? Token Flow Diagram

```
API Call
   ?
   ?
Read TKN from DB ?????????
   ?                     ?
   ?                     ?
TKN NULL/Expired?        ?
   ?                     ?
   ?? NO ?????????????????
   ?   (Use existing token)
   ?
   ?? YES
       ?
       ?
   Call RMS Auth API
   (POST authToken)
       ?
       ?
   Parse Response:
   - token
   - expiryDate
       ?
       ?
   UPDATE INTERFACE_SETTINGS
   SET TKN = token,
       EXPIRY_DT = expiryDate
       ?
       ?
   Re-Read TKN from DB ???? MANDATORY
       ?
       ?
   Use Token from DB
   (Never use response token)
```

---

## ?? Quick Troubleshooting

### Token Not Generated
```sql
-- Check credentials
SELECT APP_ID, CENTER_ID 
FROM INTERFACE_SETTINGS 
WHERE INT_TYPE = 'RMS';

-- Should show:
-- APP_ID: 1243
-- CENTER_ID: 11281
```

### Token Expired Immediately
```sql
-- Check expiry date
SELECT EXPIRY_DT, GETDATE() as Now 
FROM INTERFACE_SETTINGS 
WHERE INT_TYPE = 'RMS';

-- EXPIRY_DT should be > Now
```

### Token Not Reused
```sql
-- Check if EXPIRY_DT is set
SELECT TKN, EXPIRY_DT 
FROM INTERFACE_SETTINGS 
WHERE INT_TYPE = 'RMS';

-- If EXPIRY_DT is NULL, token generation failed
```

---

## ? Success Criteria

- [ ] EXPIRY_DT column exists in INTERFACE_SETTINGS
- [ ] RMS credentials configured (APP_ID, CENTER_ID, etc.)
- [ ] First API call generates token
- [ ] TKN and EXPIRY_DT stored in database
- [ ] Second API call reuses same token
- [ ] Token expires based on EXPIRY_DT (not 24 hours)
- [ ] Expired token triggers new generation
- [ ] Token always read from database

---

## ?? Key Changes Summary

### Before (Old)
- ? Token expiry: 24-hour calculation from U_DT
- ? Auth request: Generic format
- ? Auth URL: From configuration
- ? Token might be cached in memory

### After (Updated)
- ? Token expiry: From RMS `expiryDate` response
- ? Auth request: Exact RMS format
- ? Auth URL: Hardcoded `restapi8.rmscloud.com/authToken`
- ? Token ONLY from database (single source of truth)
- ? EXPIRY_DT column for token expiry
- ? Mandatory re-read after token generation

---

## ?? Quick Commands

### Clear Token (Force New Generation)
```sql
UPDATE INTERFACE_SETTINGS 
SET TKN = NULL, EXPIRY_DT = NULL 
WHERE INT_TYPE = 'RMS';
```

### View Token Details
```sql
SELECT 
    LEFT(TKN, 50) + '...' as TokenPreview,
    EXPIRY_DT,
    DATEDIFF(HOUR, GETDATE(), EXPIRY_DT) as RemainingHours,
    CASE 
        WHEN EXPIRY_DT < GETDATE() THEN 'Expired'
        ELSE 'Valid'
    END as Status
FROM INTERFACE_SETTINGS 
WHERE INT_TYPE = 'RMS';
```

### Test Token Expiry
```sql
-- Set expiry to 1 hour ago
UPDATE INTERFACE_SETTINGS 
SET EXPIRY_DT = DATEADD(HOUR, -1, GETDATE())
WHERE INT_TYPE = 'RMS';

-- Call API - should generate new token
```

---

**Status:** ? Updated & Ready

**Date:** January 10, 2025

**Next:** Run database setup and test!
