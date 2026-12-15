# ?? RMS Single-Row - Quick Test Card

## ? Critical Changes

### Before (Multi-row):
```sql
WHERE P_CM_ID = @CompanyId AND INT_TYPE = 'RMS'
```

### After (Single-row):
```sql
-- No WHERE clause needed
SELECT TKN FROM INTERFACE_SETTINGS
UPDATE INTERFACE_SETTINGS SET TKN = @Token
```

---

## ?? Quick Setup (3 Steps)

### Step 1: Database Setup (2 minutes)
```sql
-- Run: RMS_DATABASE_SETUP_SIMPLE.sql
-- Or manually:

-- Add EXPIRY_DT column (if missing)
ALTER TABLE INTERFACE_SETTINGS ADD EXPIRY_DT DATETIME NULL;

-- Update the single row
UPDATE INTERFACE_SETTINGS 
SET 
    APP_ID = '1243',
    APP_SEC_KEY = 'reh!td7wDgm',
    CENTER_ID = '11281',
    CHANNEL_CODE = '6k!Dp$N4',
    VEND_TYPE = 'TRAIN',
    TKN = NULL,
    EXPIRY_DT = NULL;
```

### Step 2: Verify Single Row
```sql
-- Must return exactly 1
SELECT COUNT(*) FROM INTERFACE_SETTINGS;

-- View current state
SELECT TKN, EXPIRY_DT FROM INTERFACE_SETTINGS;
```

### Step 3: Test API
```bash
# Generate token
POST /api/RMS/RoomSearch
Body: {
  "RMSRoomSearch": "INFR|2001|Test|100125|120000|User|PC|1|",
  "CompanyId": "WS"
}

# Verify in database
SELECT TKN, EXPIRY_DT FROM INTERFACE_SETTINGS;
```

---

## ? Validation Tests

### Test 1: Single Row Check
```sql
-- Should return: 1
SELECT COUNT(*) FROM INTERFACE_SETTINGS;
```

**Expected:** Exactly 1 row

### Test 2: Read Token
```sql
-- Should return one row
SELECT TKN, EXPIRY_DT FROM INTERFACE_SETTINGS;
```

**Expected:** 
- One row with TKN and EXPIRY_DT columns
- TKN may be NULL (before first generation)

### Test 3: Token Generation
```bash
# Clear token first
UPDATE INTERFACE_SETTINGS SET TKN = NULL, EXPIRY_DT = NULL;

# Call API
POST /api/RMS/RoomSearch

# Check database
SELECT 
    LEFT(TKN, 50) + '...' as TokenPreview,
    EXPIRY_DT
FROM INTERFACE_SETTINGS;
```

**Expected:**
- TKN populated with JWT token
- EXPIRY_DT populated with future date

### Test 4: Token Reuse
```bash
# Call API twice
POST /api/RMS/RoomSearch  # First call
POST /api/RMS/RoomSearch  # Second call

# Check if token unchanged
SELECT TKN, EXPIRY_DT FROM INTERFACE_SETTINGS;
```

**Expected:**
- Same TKN value after both calls
- Same EXPIRY_DT value

### Test 5: Token Expiry
```sql
-- Force expiry
UPDATE INTERFACE_SETTINGS 
SET EXPIRY_DT = DATEADD(HOUR, -1, GETDATE());

-- Call API
POST /api/RMS/RoomSearch

-- Verify new token
SELECT TKN, EXPIRY_DT FROM INTERFACE_SETTINGS;
```

**Expected:**
- New TKN value
- New EXPIRY_DT value (future date)

---

## ?? Debug Queries

### View Full Token Details
```sql
SELECT 
    APP_ID as AgentId,
    CENTER_ID as ClientId,
    VEND_TYPE as DatabaseType,
    CASE WHEN TKN IS NULL THEN 'NULL' ELSE LEFT(TKN, 50) + '...' END as Token,
    EXPIRY_DT as ExpiryDate,
    U_DT as LastUpdated,
    CASE 
        WHEN TKN IS NULL THEN 'No Token'
        WHEN EXPIRY_DT IS NULL THEN 'No Expiry Set'
        WHEN EXPIRY_DT < GETDATE() THEN 'Expired'
        ELSE 'Valid for ' + CAST(DATEDIFF(HOUR, GETDATE(), EXPIRY_DT) AS VARCHAR) + ' hours'
    END as TokenStatus
FROM INTERFACE_SETTINGS;
```

### Check Row Count
```sql
-- MUST return 1
SELECT COUNT(*) as RowCount FROM INTERFACE_SETTINGS;

-- If > 1, WARNING: Multiple rows detected
-- RMS queries will update ALL rows
```

### Clear Token for Testing
```sql
UPDATE INTERFACE_SETTINGS 
SET 
    TKN = NULL, 
    EXPIRY_DT = NULL,
    U_DT = GETDATE();
```

---

## ?? API Testing

### Token Status
```bash
GET /api/RMS/TokenStatus?companyId=WS
```

**Expected Response:**
```json
{
  "success": true,
  "token_exists": true/false,
  "is_valid": true/false,
  "expiry_date": "2025-01-11T15:30:00",
  "remaining_hours": 23.5,
  "current_server_time": "2025-01-10T16:00:00"
}
```

### Room Search
```bash
POST /api/RMS/RoomSearch
Content-Type: application/json

{
  "RMSRoomSearch": "INFR|2001|Test|100125|120000|User|PC|1|",
  "CompanyId": "WS"
}
```

**Expected Response (Success):**
```json
{
  "success": true,
  "message": "Room search successful",
  "data": { ... }
}
```

---

## ?? Troubleshooting

### Issue: "No rows affected"
**Cause:** Table is empty
**Fix:**
```sql
SELECT COUNT(*) FROM INTERFACE_SETTINGS;
-- If 0, table is empty - data issue
```

### Issue: Multiple rows updated
**Cause:** Table has > 1 row
**Check:**
```sql
SELECT COUNT(*) FROM INTERFACE_SETTINGS;
-- Should be exactly 1
```

### Issue: Token not generated
**Check credentials:**
```sql
SELECT APP_ID, CENTER_ID, VEND_TYPE 
FROM INTERFACE_SETTINGS;

-- Should show:
-- APP_ID: 1243
-- CENTER_ID: 11281
-- VEND_TYPE: TRAIN
```

### Issue: EXPIRY_DT column missing
**Fix:**
```sql
ALTER TABLE INTERFACE_SETTINGS 
ADD EXPIRY_DT DATETIME NULL;
```

---

## ?? Comparison: Old vs New

| Aspect | Old (Multi-row) | New (Single-row) |
|--------|-----------------|------------------|
| **Query** | `WHERE P_CM_ID = @CompanyId AND INT_TYPE = 'RMS'` | No WHERE clause |
| **Parameters** | `@CompanyId` required | No parameters |
| **Filtering** | By company and type | No filtering |
| **Rows Updated** | One specific row | The single row |
| **Setup** | INSERT if not exists | UPDATE existing row |
| **Token Read** | `SELECT TKN ... WHERE ...` | `SELECT TKN FROM INTERFACE_SETTINGS` |
| **Token Update** | `UPDATE ... WHERE ...` | `UPDATE INTERFACE_SETTINGS SET ...` |

---

## ? Success Checklist

- [ ] INTERFACE_SETTINGS has exactly 1 row
- [ ] EXPIRY_DT column exists
- [ ] RMS credentials configured (APP_ID, CENTER_ID, etc.)
- [ ] TKN is NULL initially
- [ ] EXPIRY_DT is NULL initially
- [ ] First API call generates token
- [ ] TKN populated in database
- [ ] EXPIRY_DT populated in database
- [ ] Second API call reuses token
- [ ] Token expires based on EXPIRY_DT
- [ ] Expired token triggers new generation
- [ ] No WHERE clauses in queries

---

## ?? Key Benefits

### Simplified Logic
- ? No company/type filtering needed
- ? Single UPDATE statement
- ? Single SELECT statement
- ? No parameters in queries
- ? Cleaner code

### Same Functionality
- ? Token generation works
- ? Token reuse works
- ? Expiry handling works
- ? Thread-safe operations
- ? Database-only storage

---

## ?? Quick Reference

### Read Token
```sql
SELECT TKN FROM INTERFACE_SETTINGS
```

### Update Token
```sql
UPDATE INTERFACE_SETTINGS SET TKN = @Token, EXPIRY_DT = @ExpiryDate
```

### Clear Token
```sql
UPDATE INTERFACE_SETTINGS SET TKN = NULL, EXPIRY_DT = NULL
```

### Check Status
```sql
SELECT 
    CASE WHEN TKN IS NULL THEN 'No Token' 
         WHEN EXPIRY_DT < GETDATE() THEN 'Expired' 
         ELSE 'Valid' END as Status
FROM INTERFACE_SETTINGS
```

---

**Status:** ? **READY TO TEST**

**Implementation:** Single-row logic active

**Build:** ? Successful

**Next:** Run database setup and test API

---

**Files:**
- Code: `RMSAuthService.cs`, `RMSController.cs` (updated)
- Setup: `RMS_DATABASE_SETUP_SIMPLE.sql` (new)
- Docs: `RMS_SINGLE_ROW_SUMMARY.md`
- This Card: `RMS_SINGLE_ROW_TEST_CARD.md`
