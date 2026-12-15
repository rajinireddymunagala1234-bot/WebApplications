# ?? RMS Integration - Quick Reference Card

## ?? Base URL
```
Development: https://localhost:5002
Production:  https://your-domain
```

---

## ?? Quick Test Commands

### 1?? Health Check
```bash
curl -X GET "https://localhost:5002/api/RMS"
```

### 2?? Room Search (Main API)
```bash
curl -X POST "https://localhost:5002/api/RMS/RoomSearch" \
  -H "Content-Type: application/json" \
  -d '{
    "RMSRoomSearch": "INFR|2001|Sekar|250320|123029|Sravan Pittala|ITMGR-DESKTOP|1|",
    "CompanyId": "WS"
  }'
```

### 3?? Check Token Status
```bash
curl -X GET "https://localhost:5002/api/RMS/TokenStatus?companyId=WS"
```

### 4?? Force Token Refresh
```bash
curl -X POST "https://localhost:5002/api/RMS/RefreshToken" \
  -H "Content-Type: application/json" \
  -d '{ "CompanyId": "WS" }'
```

---

## ?? Input Format Reference

### Pipe-Delimited String
```
Field 1: INFR              ? Interface Type
Field 2: 2001              ? Room Number
Field 3: Sekar             ? Guest Name
Field 4: 250320            ? Check-in Date (DDMMYY)
Field 5: 123029            ? Time Reference
Field 6: Sravan Pittala    ? Created By
Field 7: ITMGR-DESKTOP     ? Workstation
Field 8: 1                 ? Status
```

### Example Variations
```
"INFR|2001|Sekar|250320|123029|Sravan Pittala|ITMGR-DESKTOP|1|"
"INFR|3005|John Doe|100125|143015|Admin User|SERVER01|1|"
"INFR|1050|Jane Smith|150125|090030|Front Desk|PC-RECEPTION|1|"
```

---

## ? Success Response Example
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
  }
}
```

---

## ? Error Response Example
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

## ?? Token Lifecycle

```
Token Valid: < 24 hours ? Reuse existing token
Token Expired: >= 24 hours ? Auto-generate new token
Token Missing: ? Auto-generate new token
```

**Storage:**
- Table: `INTERFACE_SETTINGS`
- Token Column: `TKN`
- Date Column: `U_DT`

---

## ??? Database Query

```sql
-- View current token status
SELECT 
    P_CM_ID as CompanyId,
    INT_TYPE as InterfaceType,
    TKN as Token,
    U_DT as CreatedDate,
    DATEDIFF(HOUR, U_DT, GETDATE()) as Age_Hours,
    CASE 
        WHEN DATEDIFF(HOUR, U_DT, GETDATE()) < 24 THEN 'Valid'
        ELSE 'Expired'
    END as Status
FROM INTERFACE_SETTINGS 
WHERE INT_TYPE = 'RMS';

-- Update RMS configuration
UPDATE INTERFACE_SETTINGS 
SET 
    CALL_URL = 'https://rms-api.example.com/auth/token',
    CNCL_URL = 'https://rms-api.example.com/rooms/search',
    APP_ID = 'your_client_id',
    APP_SEC_KEY = 'your_client_secret'
WHERE P_CM_ID = 'WS' AND INT_TYPE = 'RMS';
```

---

## ?? Postman Collection

### Request 1: Room Search
```
Method: POST
URL: {{baseUrl}}/api/RMS/RoomSearch
Headers:
  Content-Type: application/json
Body:
{
  "RMSRoomSearch": "INFR|2001|Sekar|250320|123029|Sravan Pittala|ITMGR-DESKTOP|1|",
  "CompanyId": "WS"
}
```

### Request 2: Token Status
```
Method: GET
URL: {{baseUrl}}/api/RMS/TokenStatus?companyId=WS
```

### Request 3: Refresh Token
```
Method: POST
URL: {{baseUrl}}/api/RMS/RefreshToken
Headers:
  Content-Type: application/json
Body:
{
  "CompanyId": "WS"
}
```

---

## ?? Common Issues & Fixes

### Issue: "Token not found"
```sql
-- Check if RMS entry exists
SELECT * FROM INTERFACE_SETTINGS WHERE INT_TYPE = 'RMS';

-- If missing, insert it
INSERT INTO INTERFACE_SETTINGS (P_CM_ID, INT_TYPE, CALL_URL, APP_ID, APP_SEC_KEY)
VALUES ('WS', 'RMS', 'https://api-url', 'client-id', 'client-secret');
```

### Issue: "Invalid input"
```
? Check pipe delimiter: | (not comma or semicolon)
? Ensure at least 3 fields present
? Remove extra spaces between delimiters
```

### Issue: "Database connection error"
```json
// Check appsettings.json
{
  "ConnectionStrings": {
    "DefaultConnection": "server=...;database=...;uid=...;password=..."
  }
}
```

---

## ?? Response Status Codes

| Code | Meaning | Action |
|------|---------|--------|
| 200 | Success | Request completed successfully |
| 400 | Bad Request | Check input format |
| 401 | Unauthorized | Token expired (auto-retry triggered) |
| 404 | Not Found | Check database configuration |
| 500 | Server Error | Check logs for details |

---

## ?? Token Auto-Retry Logic

```
Request ? Get Token from DB ? Call RMS API
                                    ?
                              401 Unauthorized?
                                    ?
                              Force New Token
                                    ?
                              Retry RMS API
                                    ?
                              Return Response
```

**Max Retries:** 1 (automatic)

---

## ?? Validation Checklist

Before calling API:
- [ ] RMSRoomSearch string formatted correctly
- [ ] All required fields present (1-3)
- [ ] Pipe delimiter used (|)
- [ ] CompanyId provided (or default used)

---

## ?? Test Scenarios

### Scenario 1: New Token Generation
1. Clear token: `UPDATE INTERFACE_SETTINGS SET TKN='', U_DT=NULL WHERE INT_TYPE='RMS'`
2. Call Room Search API
3. Check token generated: `SELECT TKN, U_DT FROM INTERFACE_SETTINGS WHERE INT_TYPE='RMS'`

### Scenario 2: Token Reuse
1. Generate token (call API)
2. Call Room Search API again immediately
3. Verify same token used (check logs)

### Scenario 3: Token Expiry
1. Set old date: `UPDATE INTERFACE_SETTINGS SET U_DT=DATEADD(DAY, -2, GETDATE()) WHERE INT_TYPE='RMS'`
2. Call Room Search API
3. Verify new token generated

---

## ?? Support Contacts

**Development Team:**
- Email: dev-support@example.com
- Slack: #rms-integration

**Documentation:**
- Full Guide: `RMS_INTEGRATION_GUIDE.md`
- This Card: `RMS_QUICK_REFERENCE.md`

---

## ? Performance Tips

? Token cached for 24 hours - no performance overhead  
? Thread-safe implementation - supports concurrent requests  
? Single database query per request  
? Automatic retry on token expiry  

---

## ?? Quick Win

**Copy-paste this to test immediately:**

```bash
# PowerShell / Command Prompt
curl -X POST "https://localhost:5002/api/RMS/RoomSearch" ^
  -H "Content-Type: application/json" ^
  -d "{\"RMSRoomSearch\": \"INFR|2001|Sekar|250320|123029|Sravan Pittala|ITMGR-DESKTOP|1|\", \"CompanyId\": \"WS\"}"
```

```bash
# Linux / macOS / Git Bash
curl -X POST "https://localhost:5002/api/RMS/RoomSearch" \
  -H "Content-Type: application/json" \
  -d '{"RMSRoomSearch": "INFR|2001|Sekar|250320|123029|Sravan Pittala|ITMGR-DESKTOP|1|", "CompanyId": "WS"}'
```

---

**Version:** 1.0.0  
**Last Updated:** January 10, 2025  
**Status:** ? Production Ready

---

## ?? Next Steps

1. Start application: `dotnet run` or F5 in Visual Studio
2. Test health check: `curl https://localhost:5002/api/RMS`
3. Configure database (see Database Query section)
4. Test room search with sample data
5. Monitor token lifecycle

**Need help?** See full documentation: `RMS_INTEGRATION_GUIDE.md`
