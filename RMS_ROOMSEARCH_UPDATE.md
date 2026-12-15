# RMS Room Search API - Updated Implementation

## Summary of Changes

The `RoomSearch` method in `RMSController.cs` has been updated with new logic while preserving all existing authentication, token management, and database functionality.

## Key Changes

### 1. Input Parsing Logic (Position-Based)
Input string is now split by pipe delimiter (`|`) and mapped by **index position**:

```
Input: "INFR|2001|Sekar|250320|123029|Sravan Pittala|ITMGR-DESKTOP|1|"

Mapping:
- Index 0: Interface Type (INFR) - not used
- Index 1: Reservation ID (2001) ? reservationIds[0]
- Index 2: Guest Surname (Sekar) ? guestSurname[0]
- Index 3: Check-in Date (250320) - not used
- Index 4: Time Reference (123029) - not used
- Index 5: Area Name (Sravan Pittala) ? areaNameLike
- Index 6: Workstation (ITMGR-DESKTOP) - not used
- Index 7: Status Indicator (1) ? determines listOfStatus
```

### 2. Dynamic JSON Request Building
The method now builds a JSON request dynamically based on parsed values:

```json
{
  "guestSurname": ["Sekar"],
  "areaNameLike": "Sravan Pittala",
  "reservationIds": ["2001"],
  "listOfStatus": ["Confirmed"]  // or ["Arrived"]
}
```

**Status Logic:**
- If `indicator` (index 7) = `"1"` ? `listOfStatus = ["Confirmed"]`
- Otherwise ? `listOfStatus = ["Arrived"]`

### 3. Direct RMS API Call
The method now calls the RMS API directly:

**URL:** `https://restapi8.rmscloud.com/reservations/search?limit=100&modelType=basic&offset=0`

**Method:** `POST`

**Headers:** 
- `Authorization: Bearer {token}` (token obtained from existing auth service)

### 4. Logging Implementation
After receiving the API response, the method logs:

```csharp
_common.LogFileErrInv("step4", $"RoomStatus {reservationId}");
_common.LogFileErrInv("RMS_Response", responseBody);
```

On error:
```csharp
_common.LogFileErrInv("RMS_Error", $"{ex.Message}\n{ex.StackTrace}");
```

## What Was NOT Changed

? **Authentication Logic** - Unchanged, still uses `RMSAuthService.GetValidTokenAsync()`

? **Token Management** - Unchanged, existing token storage/retrieval from database

? **Database Logic** - Unchanged, still uses `_common.fnGetLocConString()`

? **Method Signature** - Unchanged, still accepts `RMSRoomSearchInputModel`

? **Other Methods** - `GetTokenStatus()` and `RefreshToken()` remain unchanged

? **Services** - No changes to `RMSAuthService` or `RMSRoomSearchService`

## Request/Response Examples

### Request
```json
POST /api/RMS/RoomSearch
Content-Type: application/json

{
  "rmsRoomSearch": "INFR|2001|Sekar|250320|123029|Sravan Pittala|ITMGR-DESKTOP|1|",
  "companyId": "DEFAULT",
  "propertyId": "DEFAULT"
}
```

### Success Response
```json
{
  "success": true,
  "message": "Room search successful",
  "status_code": "OK",
  "data": { /* RMS API response data */ },
  "raw_response": "{ ... }",
  "response_time": 1234.56,
  "request": {
    "guestSurname": ["Sekar"],
    "areaNameLike": "Sravan Pittala",
    "reservationIds": ["2001"],
    "listOfStatus": ["Confirmed"]
  }
}
```

### Error Response
```json
{
  "success": false,
  "message": "RMS API returned error",
  "status_code": "BadRequest",
  "error_details": "HTTP 400",
  "raw_response": "{ ... }",
  "response_time": 234.56,
  "request": { ... }
}
```

## Validation Rules

1. **Input Required**: `RMSRoomSearch` cannot be null or empty
2. **Field Count**: Must contain at least 8 pipe-delimited fields
3. **Reservation ID**: Required (index 1), cannot be empty
4. **Connection String**: Must be resolved successfully

## Dependencies

- `IHttpClientFactory` - Added to controller constructor for direct HTTP calls
- `RMSAuthService` - Existing, provides token management
- `ICommon` - Existing, provides connection string resolution and logging

## Testing

Test with the following input formats:

**Status = 1 (Confirmed):**
```
INFR|2001|Sekar|250320|123029|Sravan Pittala|ITMGR-DESKTOP|1|
```

**Status = 0 (Arrived):**
```
INFR|2001|Sekar|250320|123029|Sravan Pittala|ITMGR-DESKTOP|0|
```

## Implementation Notes

- **No hardcoded values** - All values extracted dynamically from input string
- **Existing patterns preserved** - Uses same HttpClient and JSON serialization patterns
- **Logging added** - All responses and errors logged using existing `_common.LogFileErrInv()`
- **Production-ready** - Minimal, clean code with proper error handling

## Build Status

? **Build Successful** - No compilation errors
