# RMS 401 Unauthorized - Troubleshooting Guide

## Problem
Getting 401 Unauthorized error when calling RMS Room Search API even though token exists in database.

## Root Cause Analysis

### Possible Causes:
1. **Token Expired During Request** - Token was valid when retrieved but expired before API call
2. **Wrong Token Format** - Token not properly formatted in Authorization header
3. **Invalid Token in Database** - Token in database is incorrect or corrupted
4. **RMS API Credentials Wrong** - Token generated with wrong credentials
5. **Training vs Production Database** - Token generated for wrong environment

## Solution Implemented

### 1. **Token Retry Logic Added**
The `RoomSearch` method now includes automatic retry logic:

```csharp
// Step 1: Get token and try API call
var authToken = await _authService.GetValidTokenAsync(connectionString, companyId);
var (success, statusCode, responseBody, responseTime) = await CallRMSApiAsync(authToken, requestBody);

// Step 2: If 401 Unauthorized, clear token and retry with new token
if (!success && statusCode == System.Net.HttpStatusCode.Unauthorized)
{
    // Clear existing token
    await ClearTokenInDatabaseAsync(connectionString);
    
    // Get fresh token
    authToken = await _authService.GetValidTokenAsync(connectionString, companyId);
    
    // Retry API call
    (success, statusCode, responseBody, responseTime) = await CallRMSApiAsync(authToken, requestBody);
}
```

### 2. **Helper Methods Added**

#### `CallRMSApiAsync()` - Centralized API Call
```csharp
private async Task<(bool success, HttpStatusCode statusCode, string responseBody, double responseTime)> 
    CallRMSApiAsync(string authToken, object requestBody)
{
    // Build request
    var jsonContent = JsonSerializer.Serialize(requestBody, camelCaseOptions);
    
    // Call RMS API
    httpClient.DefaultRequestHeaders.Add("Authorization", $"Bearer {authToken}");
    var response = await httpClient.PostAsync(rmsApiUrl, content);
    
    // Return results
    return (response.IsSuccessStatusCode, response.StatusCode, responseBody, responseTime);
}
```

#### `ClearTokenInDatabaseAsync()` - Force Token Refresh
```csharp
private async Task ClearTokenInDatabaseAsync(string connectionString)
{
    // Clear token to force regeneration
    var clearQuery = "UPDATE INTERFACE_SETTINGS SET TKN = '', U_DT = @UpdateDate";
    await command.ExecuteNonQueryAsync();
}
```

## Testing Steps

### Step 1: Check Token Status
```http
GET https://localhost:7777/api/RMS/TokenStatus?companyId=DEFAULT
```

Expected response:
```json
{
  "success": true,
  "token_exists": true,
  "is_valid": true,
  "expiry_date": "2025-02-01T10:30:00",
  "remaining_hours": 23.5
}
```

### Step 2: Test Room Search (Will Auto-Retry on 401)
```http
POST https://localhost:7777/api/RMS/RoomSearch
Content-Type: application/json

{
  "rmsRoomSearch": "INFR|2001|Sekar|250320|123029|Sravan Pittala|ITMGR-DESKTOP|1|",
  "companyId": "DEFAULT"
}
```

### Step 3: Check Logs
Check the log files for:
- `step4` - Room status request
- `RMS_Response` - API response
- `RMS_TokenExpired` - Token refresh triggered
- `RMS_Error` - Any errors

## Manual Token Refresh

If issues persist, manually refresh the token:

```http
POST https://localhost:7777/api/RMS/RefreshToken
Content-Type: application/json

{
  "companyId": "DEFAULT"
}
```

## Database Verification

### Check Token in Database
```sql
SELECT 
    TKN as 'Token (First 50 chars)',
    LEN(TKN) as 'Token Length',
    TKN_EXPIRY as 'Expiry Date',
    CASE 
        WHEN TKN_EXPIRY > GETDATE() THEN 'VALID'
        ELSE 'EXPIRED'
    END as 'Status',
    DATEDIFF(HOUR, GETDATE(), TKN_EXPIRY) as 'Hours Remaining'
FROM INTERFACE_SETTINGS
```

### Check RMS Credentials
```sql
SELECT 
    APP_ID as 'AgentId',
    APP_SEC_KEY as 'AgentPassword',
    CENTER_ID as 'ClientId',
    CHANNEL_CODE as 'ClientPassword',
    VEND_TYPE as 'Environment'
FROM INTERFACE_SETTINGS
```

Expected values for **Training Environment**:
- AgentId: `1243`
- AgentPassword: `reh!td7wDgm`
- ClientId: `11281`
- ClientPassword: `6k!Dp$N4`
- Environment: `TRAIN` or `TEST`

## Common Issues & Solutions

### Issue 1: Token is NULL or Empty
**Solution:** Call `/RefreshToken` endpoint to generate new token

### Issue 2: Token Exists but Always Returns 401
**Possible Causes:**
- Token generated with wrong credentials
- Token for wrong environment (TRAIN vs PROD)
- RMS API endpoint changed

**Solution:** 
1. Verify credentials in database match RMS requirements
2. Clear token: `UPDATE INTERFACE_SETTINGS SET TKN = ''`
3. Call API again - will auto-generate new token

### Issue 3: Token Expiry Date Wrong
**Solution:** Token expiry is set by RMS API response, check RMS API response in logs

### Issue 4: 401 Even After Retry
**Possible Causes:**
- RMS API credentials are incorrect
- RMS account suspended/expired
- Wrong RMS API endpoint

**Solution:**
1. Test RMS authentication API directly:
```bash
curl -X POST https://restapi8.rmscloud.com/authToken \
  -H "Content-Type: application/json" \
  -d '{
    "agentId": 1243,
    "agentPassword": "reh!td7wDgm",
    "clientId": 11281,
    "clientPassword": "6k!Dp$N4",
    "useTrainingDatabase": true,
    "moduleType": ["PointofSale"]
  }'
```

2. If authentication fails, contact RMS support for correct credentials

## Flow Diagram

```
User Request
    ?
Parse Input (pipe-delimited)
    ?
Get Token from DB (via RMSAuthService)
    ?
Call RMS API
    ?
    ?? Success (200) ? Return Data
    ?
    ?? 401 Unauthorized
        ?
        Clear Token in DB
        ?
        Generate New Token (via RMS authToken API)
        ?
        Retry RMS API Call
        ?
        ?? Success (200) ? Return Data
        ?? Still 401 ? Return Error (Check Credentials)
```

## What Changed

### Before (Original Code)
- Single API call attempt
- No token retry logic
- Manual token refresh needed

### After (Updated Code)
- **Automatic token retry** on 401
- **Centralized API call** method
- **Token clearing** helper method
- **Enhanced logging** at each step

## Important Notes

?? **Application Restart Required**
The code changes require restarting the application (not just hot reload).

? **No Breaking Changes**
- Method signature unchanged
- Request/response format unchanged
- Database schema unchanged
- Token generation logic unchanged

? **Backward Compatible**
- Old requests still work
- Existing services not modified
- Same input format

## Next Steps

1. **Stop the application**
2. **Rebuild the project**
3. **Restart the application**
4. **Test with the same request**
5. **Check logs for retry messages**

If 401 persists after retry, the issue is likely with RMS credentials or account status.
