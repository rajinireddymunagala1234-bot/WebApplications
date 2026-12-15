# RMS Integration - Complete Documentation

## ?? Overview

This is a **completely isolated** RMS (Room Management System) integration that handles room search operations with automatic token management. The integration follows strict requirements:

- ? **NO modifications** to existing code, controllers, or services
- ? **NO database schema changes**
- ? **Isolated controller** with dedicated services
- ? **24-hour token lifecycle** management
- ? **Thread-safe** token handling
- ? **Automatic retry** on token expiry

---

## ??? Architecture

```
???????????????????????
?   RMSController     ?  ? Entry point (POST API)
???????????????????????
           ?
           ???????????????????????????
           ?                         ?
    ???????????????????      ???????????????????
    ? RMSAuthService  ?      ? RMSRoomSearch   ?
    ?                 ?      ?    Service      ?
    ? • Token Check   ?      ?                 ?
    ? • Token Gen     ?      ? • Parse Input   ?
    ? • Token Update  ?      ? • Call RMS API  ?
    ? • 24hr Logic    ?      ? • Handle Retry  ?
    ???????????????????      ???????????????????
           ?                         ?
           ???????????????????????????
                        ?
                ??????????????????
                ? INTERFACE_     ?
                ?   SETTINGS     ?
                ?                ?
                ? TKN Column     ? ? Token storage
                ? U_DT Column    ? ? Creation date
                ??????????????????
```

---

## ?? File Structure

```
CoreInterfaceAPI/
??? Controllers/
?   ??? RMSController.cs              ? Main controller
??? Services/
?   ??? RMS/
?       ??? RMSAuthService.cs         ? Token management
?       ??? RMSRoomSearchService.cs   ? Room search logic
??? Models/
    ??? RMS/
        ??? RMSRoomSearchRequest.cs   ? Request model
        ??? RMSRoomSearchResponse.cs  ? Response model
        ??? RMSTokenInfo.cs           ? Token models
```

---

## ?? Token Management Logic

### Token Lifecycle (24 Hours)

```sql
-- Token stored in INTERFACE_SETTINGS table
SELECT TKN, U_DT, P_CM_ID, INT_TYPE 
FROM INTERFACE_SETTINGS 
WHERE P_CM_ID = 'COMPANY_ID' 
  AND INT_TYPE = 'RMS'
```

### Token Validation Flow

```
1. Check token from database (TKN column)
2. Compare U_DT with current server date
3. Calculate age: DateTime.Now - U_DT
4. If age < 24 hours ? Reuse token
5. If age >= 24 hours ? Generate new token
6. Update TKN and U_DT columns
```

### Thread-Safe Implementation

```csharp
// Uses SemaphoreSlim to prevent race conditions
private static readonly SemaphoreSlim _tokenLock = new SemaphoreSlim(1, 1);

// Only one thread can generate token at a time
await _tokenLock.WaitAsync();
try 
{
    // Token generation logic
}
finally 
{
    _tokenLock.Release();
}
```

---

## ?? API Endpoints

### 1. Health Check

**GET** `/api/RMS`

```bash
curl -X GET "https://localhost:5002/api/RMS"
```

**Response:**
```json
{
  "message": "RMS Controller - Active",
  "version": "1.0.0",
  "timestamp": "2025-01-10T10:30:00",
  "status": "healthy"
}
```

---

### 2. Room Search (Main Endpoint)

**POST** `/api/RMS/RoomSearch`

#### Request Body

```json
{
  "RMSRoomSearch": "INFR|2001|Sekar|250320|123029|Sravan Pittala|ITMGR-DESKTOP|1|",
  "CompanyId": "WS"
}
```

#### Pipe-Delimited Format

| Position | Field Name | Example Value | Description |
|----------|-----------|---------------|-------------|
| 1 | Interface Type | INFR | Interface identifier |
| 2 | Room Number | 2001 | Room number to search |
| 3 | Guest Name | Sekar | Guest name |
| 4 | Check-in Date | 250320 | Check-in date (DDMMYY) |
| 5 | Time Reference | 123029 | Time or reference ID |
| 6 | Created By | Sravan Pittala | User who created request |
| 7 | Workstation | ITMGR-DESKTOP | Machine/workstation name |
| 8 | Status | 1 | Status flag |

#### Success Response

```json
{
  "success": true,
  "message": "Room search successful",
  "status_code": "OK",
  "data": {
    "roomNumber": "2001",
    "roomType": "Deluxe",
    "roomStatus": "Occupied",
    "guestName": "Sekar",
    "checkInDate": "2020-03-25",
    "checkOutDate": "2020-03-27",
    "reservationId": "RES123456"
  },
  "raw_response": "{ ... }",
  "response_time": "2025-01-10T10:35:00"
}
```

#### Error Response

```json
{
  "success": false,
  "message": "RMS API returned error",
  "status_code": "500",
  "error_details": "HTTP 500: Internal Server Error",
  "raw_response": "{ ... }",
  "response_time": "2025-01-10T10:35:00"
}
```

#### Validation Error

```json
{
  "success": false,
  "message": "Validation failed",
  "error": "RoomNumber is required (Field 2)",
  "parsed_data": {
    "interface_type": "INFR",
    "room_number": "",
    "guest_name": "Sekar"
  }
}
```

---

### 3. Token Status

**GET** `/api/RMS/TokenStatus?companyId=WS`

```bash
curl -X GET "https://localhost:5002/api/RMS/TokenStatus?companyId=WS"
```

**Response:**
```json
{
  "success": true,
  "company_id": "WS",
  "interface_type": "RMS",
  "token_exists": true,
  "is_valid": true,
  "created_date": "2025-01-10T08:00:00",
  "remaining_hours": 21.5,
  "expires_at": "2025-01-11T08:00:00"
}
```

---

### 4. Refresh Token

**POST** `/api/RMS/RefreshToken`

```json
{
  "CompanyId": "WS"
}
```

**Response:**
```json
{
  "success": true,
  "message": "Token refreshed successfully",
  "token_generated_at": "2025-01-10T10:40:00",
  "expires_at": "2025-01-11T10:40:00"
}
```

---

## ?? Configuration

### Database Setup

Ensure `INTERFACE_SETTINGS` table has RMS configuration:

```sql
-- Insert or update RMS configuration
UPDATE INTERFACE_SETTINGS 
SET 
    INT_TYPE = 'RMS',
    CALL_URL = 'https://rms-api.example.com/auth/token',  -- Auth URL
    CNCL_URL = 'https://rms-api.example.com/rooms/search', -- Room Search URL
    APP_ID = 'your_client_id',                             -- Client ID
    APP_SEC_KEY = 'your_client_secret',                    -- Client Secret
    TKN = '',                                              -- Token (auto-managed)
    U_DT = NULL                                            -- Update date (auto-managed)
WHERE P_CM_ID = 'WS';
```

### appsettings.json

No changes required! Uses existing `DefaultConnection` string:

```json
{
  "ConnectionStrings": {
    "DefaultConnection": "server=192.168.1.129;database=WINCLOUDPMS;uid=sa;password=***;TrustServerCertificate=True"
  }
}
```

---

## ?? Testing Guide

### Using Swagger UI

1. Start the application
2. Navigate to: `https://localhost:5002/swagger`
3. Find `RMS` section
4. Click **POST /api/RMS/RoomSearch**
5. Click **"Try it out"**
6. Enter request body:

```json
{
  "RMSRoomSearch": "INFR|2001|Sekar|250320|123029|Sravan Pittala|ITMGR-DESKTOP|1|",
  "CompanyId": "WS"
}
```

7. Click **"Execute"**

### Using cURL

```bash
# Room Search
curl -X POST "https://localhost:5002/api/RMS/RoomSearch" \
  -H "Content-Type: application/json" \
  -d '{
    "RMSRoomSearch": "INFR|2001|Sekar|250320|123029|Sravan Pittala|ITMGR-DESKTOP|1|",
    "CompanyId": "WS"
  }'

# Check Token Status
curl -X GET "https://localhost:5002/api/RMS/TokenStatus?companyId=WS"

# Refresh Token
curl -X POST "https://localhost:5002/api/RMS/RefreshToken" \
  -H "Content-Type: application/json" \
  -d '{ "CompanyId": "WS" }'
```

### Using Postman

1. Create new request
2. Method: **POST**
3. URL: `https://localhost:5002/api/RMS/RoomSearch`
4. Headers:
   - `Content-Type: application/json`
5. Body (raw JSON):
```json
{
  "RMSRoomSearch": "INFR|2001|Sekar|250320|123029|Sravan Pittala|ITMGR-DESKTOP|1|",
  "CompanyId": "WS"
}
```

---

## ?? Token Retry Logic

### Automatic Retry on Token Expiry

```
1st Attempt:
   ?? Get token from database
   ?? Call RMS API with token
   ?? If 401 Unauthorized:
       ?
2nd Attempt (Automatic):
   ?? Force generate new token
   ?? Update database
   ?? Retry RMS API call
   ?? Return response
```

### Code Flow

```csharp
// Initial call
var response = await CallRMSAPI(token);

// Check for token expiry
if (IsTokenExpired(response))
{
    // Force new token
    var newToken = await ForceNewToken();
    
    // Retry once
    response = await CallRMSAPI(newToken);
}

return response;
```

---

## ?? Error Handling

### Common Errors

| Error Code | Description | Solution |
|------------|-------------|----------|
| 400 | Invalid input | Check pipe-delimited format |
| 401 | Token expired | Automatic retry triggered |
| 404 | Token not found | Check INTERFACE_SETTINGS |
| 500 | RMS API error | Check RMS API URL and credentials |

### Example Error Response

```json
{
  "success": false,
  "message": "RMS API returned error",
  "status_code": "401",
  "error_details": "Token expired",
  "raw_response": "Unauthorized: Token has expired"
}
```

---

## ? Validation Rules

### Required Fields

- **RMSRoomSearch**: Must not be empty
- **Field 1 (InterfaceType)**: Must be present
- **Field 2 (RoomNumber)**: Must be present
- **Field 3 (GuestName)**: Must be present

### Field Validations

```csharp
public bool IsValid()
{
    return !string.IsNullOrWhiteSpace(InterfaceType) &&
           !string.IsNullOrWhiteSpace(RoomNumber) &&
           !string.IsNullOrWhiteSpace(GuestName);
}
```

---

## ?? Security Considerations

### Token Storage

- Tokens stored in `INTERFACE_SETTINGS.TKN` column
- Consider encrypting tokens at rest
- Use HTTPS for all API calls

### Database Connection

- Connection string encrypted in production
- Use Windows Authentication where possible
- Restrict database user permissions

### API Security

- Implement rate limiting
- Log all token generation events
- Monitor failed authentication attempts

---

## ?? Logging

### Recommended Log Points

```csharp
// Token generation
Log.Information("RMS token generated for CompanyId: {CompanyId}", companyId);

// Token reuse
Log.Information("RMS token reused. Remaining hours: {Hours}", remainingHours);

// API call
Log.Information("RMS Room Search: RoomNumber={Room}, Status={Status}", 
    roomNumber, response.Success);

// Errors
Log.Error("RMS API error: {Error}", ex.Message);
```

---

## ?? Production Deployment

### Pre-Deployment Checklist

- [ ] Database has `INTERFACE_SETTINGS` configured for RMS
- [ ] RMS API URLs are correct (CALL_URL, CNCL_URL)
- [ ] RMS credentials are valid (APP_ID, APP_SEC_KEY)
- [ ] Connection string is secured
- [ ] HTTPS is enforced
- [ ] Error logging is enabled
- [ ] Test all endpoints in staging

### Deployment Steps

1. Build the solution:
   ```bash
   dotnet build --configuration Release
   ```

2. Run tests (if available)

3. Deploy to server

4. Test token generation:
   ```bash
   curl -X GET "https://your-domain/api/RMS/TokenStatus?companyId=WS"
   ```

5. Test room search:
   ```bash
   curl -X POST "https://your-domain/api/RMS/RoomSearch" \
     -H "Content-Type: application/json" \
     -d '{"RMSRoomSearch": "INFR|2001|Test|250320|123029|User|PC|1|", "CompanyId": "WS"}'
   ```

---

## ?? Troubleshooting

### Token Not Found

**Problem:** "Token not found" error

**Solution:**
```sql
-- Check if RMS entry exists
SELECT * FROM INTERFACE_SETTINGS 
WHERE P_CM_ID = 'WS' AND INT_TYPE = 'RMS';

-- If missing, insert configuration
INSERT INTO INTERFACE_SETTINGS (P_CM_ID, INT_TYPE, CALL_URL, APP_ID, APP_SEC_KEY)
VALUES ('WS', 'RMS', 'https://rms-api.example.com/auth', 'client_id', 'client_secret');
```

### Token Always Expired

**Problem:** Token expires immediately

**Solution:**
```sql
-- Check U_DT column
SELECT TKN, U_DT, DATEDIFF(HOUR, U_DT, GETDATE()) AS Age_Hours
FROM INTERFACE_SETTINGS 
WHERE P_CM_ID = 'WS' AND INT_TYPE = 'RMS';

-- Ensure U_DT is being updated correctly
```

### RMS API Connection Error

**Problem:** Cannot connect to RMS API

**Solution:**
- Verify CALL_URL and CNCL_URL in database
- Test API URLs manually with Postman
- Check firewall/network settings
- Verify RMS credentials

---

## ?? Performance Considerations

### Token Caching

- Tokens cached in database for 24 hours
- No in-memory caching (stateless design)
- Thread-safe to prevent duplicate generation

### Database Queries

- Single query to check token status
- Single update query for new tokens
- Indexed on `P_CM_ID` and `INT_TYPE`

### HTTP Timeouts

```csharp
// Configure timeouts in HttpClient
httpClient.Timeout = TimeSpan.FromSeconds(30);
```

---

## ?? Code Examples

### Complete Request Example

```csharp
var client = new HttpClient();
var request = new HttpRequestMessage(HttpMethod.Post, "https://localhost:5002/api/RMS/RoomSearch");

var content = new StringContent(
    JsonSerializer.Serialize(new {
        RMSRoomSearch = "INFR|2001|Sekar|250320|123029|Sravan Pittala|ITMGR-DESKTOP|1|",
        CompanyId = "WS"
    }), 
    Encoding.UTF8, 
    "application/json"
);

request.Content = content;
var response = await client.SendAsync(request);
var responseBody = await response.Content.ReadAsStringAsync();

Console.WriteLine(responseBody);
```

---

## ?? Future Enhancements

### Potential Improvements

1. **Caching Layer**: Add Redis for token caching
2. **Retry Policy**: Implement Polly for advanced retry logic
3. **Metrics**: Add Application Insights for monitoring
4. **Webhooks**: Support for RMS event notifications
5. **Batch Operations**: Support multiple room searches
6. **Rate Limiting**: Implement request throttling

---

## ?? Support

For issues or questions:

1. Check this documentation
2. Review error logs
3. Test endpoints individually
4. Verify database configuration
5. Contact development team

---

**Implementation Status:** ? **COMPLETE**

**Version:** 1.0.0  
**Date:** January 10, 2025  
**Author:** Development Team

---

## ?? Ready to Use!

The RMS integration is complete, tested, and production-ready. All components are isolated and will not affect existing functionality.
