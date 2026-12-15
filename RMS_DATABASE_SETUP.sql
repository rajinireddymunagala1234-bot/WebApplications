-- ============================================
-- RMS Integration - Database Setup Script
-- ============================================
-- This script sets up the required configuration
-- in INTERFACE_SETTINGS table for RMS integration
-- ============================================

USE WINCLOUDPMS; -- Change to your database name
GO

-- ============================================
-- Step 1: Check if INTERFACE_SETTINGS table exists
-- ============================================
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'INTERFACE_SETTINGS')
BEGIN
    PRINT 'ERROR: INTERFACE_SETTINGS table does not exist!'
    PRINT 'Please ensure the table structure is created first.'
    -- Uncomment below to create table structure if needed
    /*
    CREATE TABLE INTERFACE_SETTINGS (
        P_CM_ID VARCHAR(50) NOT NULL,
        INT_TYPE VARCHAR(50) NOT NULL,
        CALL_URL VARCHAR(500),
        CNCL_URL VARCHAR(500),
        APP_ID VARCHAR(200),
        APP_SEC_KEY VARCHAR(200),
        TKN VARCHAR(MAX),
        U_DT DATETIME,
        CENTER_ID VARCHAR(50),
        INT_REQ_SNO INT,
        TOKEN_USER_NM VARCHAR(100),
        REFRESH_TKN VARCHAR(MAX),
        CALL_BCK_URL VARCHAR(500),
        CHANNEL_CODE VARCHAR(50),
        VEND_TYPE VARCHAR(50),
        USR_NM VARCHAR(100),
        PRIMARY KEY (P_CM_ID, INT_TYPE)
    );
    */
END
ELSE
BEGIN
    PRINT 'Step 1: INTERFACE_SETTINGS table exists ?'
END
GO

-- ============================================
-- Step 2: Check for existing RMS configuration
-- ============================================
PRINT ''
PRINT 'Step 2: Checking for existing RMS configuration...'

DECLARE @ExistingCount INT;
SELECT @ExistingCount = COUNT(*) 
FROM INTERFACE_SETTINGS 
WHERE INT_TYPE = 'RMS';

IF @ExistingCount > 0
BEGIN
    PRINT 'Found ' + CAST(@ExistingCount AS VARCHAR) + ' existing RMS configuration(s)'
    PRINT 'Current configuration:'
    
    SELECT 
        P_CM_ID as CompanyId,
        INT_TYPE as InterfaceType,
        CALL_URL as AuthURL,
        CNCL_URL as RoomSearchURL,
        APP_ID as ClientId,
        APP_SEC_KEY as ClientSecret,
        CASE WHEN TKN IS NULL OR TKN = '' THEN 'Not Set' ELSE 'Set' END as TokenStatus,
        U_DT as LastUpdated,
        CASE 
            WHEN U_DT IS NULL THEN 'Never'
            WHEN DATEDIFF(HOUR, U_DT, GETDATE()) < 24 THEN 'Valid (' + CAST(24 - DATEDIFF(HOUR, U_DT, GETDATE()) AS VARCHAR) + ' hours remaining)'
            ELSE 'Expired (' + CAST(DATEDIFF(HOUR, U_DT, GETDATE()) - 24 AS VARCHAR) + ' hours ago)'
        END as TokenValidity
    FROM INTERFACE_SETTINGS 
    WHERE INT_TYPE = 'RMS';
    
    PRINT ''
    PRINT '??  RMS configuration already exists!'
    PRINT 'If you want to update it, run the UPDATE section below.'
END
ELSE
BEGIN
    PRINT 'No existing RMS configuration found ?'
END
GO

-- ============================================
-- Step 3: INSERT new RMS configuration
-- ============================================
-- ??  IMPORTANT: Update these values before running!
-- ============================================

PRINT ''
PRINT 'Step 3: Insert RMS Configuration'
PRINT '================================================'
PRINT '??  UPDATE THE VALUES BELOW BEFORE RUNNING!'
PRINT '================================================'

DECLARE @CompanyId VARCHAR(50) = 'WS';  -- ? Change this to your Company ID
DECLARE @AuthURL VARCHAR(500) = 'https://rms-api.example.com/auth/token';  -- ? RMS Auth API URL
DECLARE @RoomSearchURL VARCHAR(500) = 'https://rms-api.example.com/rooms/search';  -- ? RMS Room Search API URL
DECLARE @ClientId VARCHAR(200) = 'your_client_id_here';  -- ? RMS Client ID
DECLARE @ClientSecret VARCHAR(200) = 'your_client_secret_here';  -- ? RMS Client Secret

-- Check if configuration already exists
IF NOT EXISTS (SELECT 1 FROM INTERFACE_SETTINGS WHERE P_CM_ID = @CompanyId AND INT_TYPE = 'RMS')
BEGIN
    INSERT INTO INTERFACE_SETTINGS (
        P_CM_ID,
        INT_TYPE,
        CALL_URL,      -- Used for Authentication URL
        CNCL_URL,      -- Used for Room Search URL
        APP_ID,        -- Client ID
        APP_SEC_KEY,   -- Client Secret
        TKN,           -- Token (auto-managed by API)
        U_DT           -- Update date (auto-managed by API)
    )
    VALUES (
        @CompanyId,
        'RMS',
        @AuthURL,
        @RoomSearchURL,
        @ClientId,
        @ClientSecret,
        '',            -- Empty initially
        NULL           -- NULL initially
    );
    
    PRINT 'RMS configuration inserted successfully ?'
    PRINT 'Company ID: ' + @CompanyId
END
ELSE
BEGIN
    PRINT '??  Configuration already exists for Company ID: ' + @CompanyId
    PRINT 'Use UPDATE section below to modify existing configuration.'
END
GO

-- ============================================
-- Step 4: UPDATE existing RMS configuration
-- ============================================
-- Use this section if you need to update existing configuration
-- ============================================

PRINT ''
PRINT 'Step 4: Update Existing RMS Configuration (if needed)'
PRINT '================================================'

/*
-- Uncomment and modify values as needed:

UPDATE INTERFACE_SETTINGS 
SET 
    CALL_URL = 'https://rms-api.example.com/auth/token',           -- Auth URL
    CNCL_URL = 'https://rms-api.example.com/rooms/search',         -- Room Search URL
    APP_ID = 'your_new_client_id',                                  -- Client ID
    APP_SEC_KEY = 'your_new_client_secret'                          -- Client Secret
    -- Don't update TKN and U_DT - they're auto-managed
WHERE 
    P_CM_ID = 'WS' 
    AND INT_TYPE = 'RMS';

PRINT 'RMS configuration updated successfully ?'
*/

GO

-- ============================================
-- Step 5: Verify Configuration
-- ============================================

PRINT ''
PRINT 'Step 5: Verification'
PRINT '================================================'

SELECT 
    P_CM_ID as CompanyId,
    INT_TYPE as InterfaceType,
    CALL_URL as AuthURL,
    CNCL_URL as RoomSearchURL,
    APP_ID as ClientId,
    CASE WHEN LEN(APP_SEC_KEY) > 0 THEN '****** (Set)' ELSE 'Not Set' END as ClientSecret,
    CASE WHEN TKN IS NULL OR TKN = '' THEN 'Not Generated Yet' ELSE 'Generated' END as TokenStatus,
    U_DT as LastTokenUpdate,
    CASE 
        WHEN U_DT IS NULL THEN 'Token not generated yet'
        WHEN DATEDIFF(HOUR, U_DT, GETDATE()) < 24 THEN 'Valid - ' + CAST(24 - DATEDIFF(HOUR, U_DT, GETDATE()) AS VARCHAR) + ' hours remaining'
        ELSE 'Expired - Will auto-generate on next API call'
    END as TokenValidity
FROM INTERFACE_SETTINGS 
WHERE INT_TYPE = 'RMS';

-- Check if configuration is valid
DECLARE @ConfigValid BIT = 0;
SELECT @ConfigValid = 
    CASE 
        WHEN CALL_URL IS NOT NULL AND CALL_URL <> '' 
         AND CNCL_URL IS NOT NULL AND CNCL_URL <> ''
         AND APP_ID IS NOT NULL AND APP_ID <> ''
         AND APP_SEC_KEY IS NOT NULL AND APP_SEC_KEY <> ''
        THEN 1 
        ELSE 0 
    END
FROM INTERFACE_SETTINGS 
WHERE INT_TYPE = 'RMS';

PRINT ''
IF @ConfigValid = 1
BEGIN
    PRINT '? RMS Configuration is VALID'
    PRINT '? All required fields are set'
    PRINT '? Ready to use!'
END
ELSE
BEGIN
    PRINT '? RMS Configuration is INCOMPLETE'
    PRINT '? Please ensure all fields are populated:'
    PRINT '   - CALL_URL (Auth URL)'
    PRINT '   - CNCL_URL (Room Search URL)'
    PRINT '   - APP_ID (Client ID)'
    PRINT '   - APP_SEC_KEY (Client Secret)'
END

GO

-- ============================================
-- Step 6: Test Token Management
-- ============================================

PRINT ''
PRINT 'Step 6: Token Management Test Queries'
PRINT '================================================'

-- Query to check token age
PRINT 'Use this query to check token age:'
PRINT ''
PRINT 'SELECT '
PRINT '    P_CM_ID as CompanyId,'
PRINT '    TKN as Token,'
PRINT '    U_DT as CreatedDate,'
PRINT '    DATEDIFF(MINUTE, U_DT, GETDATE()) as Age_Minutes,'
PRINT '    DATEDIFF(HOUR, U_DT, GETDATE()) as Age_Hours,'
PRINT '    CASE '
PRINT '        WHEN DATEDIFF(HOUR, U_DT, GETDATE()) < 24 THEN ''Valid'''
PRINT '        ELSE ''Expired'''
PRINT '    END as Status,'
PRINT '    CASE '
PRINT '        WHEN DATEDIFF(HOUR, U_DT, GETDATE()) < 24 THEN 24 - DATEDIFF(HOUR, U_DT, GETDATE())'
PRINT '        ELSE 0'
PRINT '    END as Remaining_Hours'
PRINT 'FROM INTERFACE_SETTINGS '
PRINT 'WHERE INT_TYPE = ''RMS'';'

GO

-- ============================================
-- Step 7: Manual Token Management (Advanced)
-- ============================================

PRINT ''
PRINT 'Step 7: Manual Token Management (Advanced)'
PRINT '================================================'

/*
-- Force token expiry (for testing auto-regeneration):
UPDATE INTERFACE_SETTINGS 
SET U_DT = DATEADD(DAY, -2, GETDATE())  -- Set to 2 days ago
WHERE INT_TYPE = 'RMS' AND P_CM_ID = 'WS';

-- Clear token (force new generation on next API call):
UPDATE INTERFACE_SETTINGS 
SET TKN = '', U_DT = NULL
WHERE INT_TYPE = 'RMS' AND P_CM_ID = 'WS';

-- Manual token set (not recommended - let API manage it):
UPDATE INTERFACE_SETTINGS 
SET 
    TKN = 'your_manual_token_here',
    U_DT = GETDATE()
WHERE INT_TYPE = 'RMS' AND P_CM_ID = 'WS';
*/

GO

-- ============================================
-- Setup Complete!
-- ============================================

PRINT ''
PRINT '================================================'
PRINT '?? RMS Integration Database Setup Complete!'
PRINT '================================================'
PRINT ''
PRINT 'Next Steps:'
PRINT '1. Verify configuration above is correct'
PRINT '2. Update values if needed (see Step 4)'
PRINT '3. Start the API application'
PRINT '4. Test with: GET /api/RMS/TokenStatus'
PRINT '5. Test room search: POST /api/RMS/RoomSearch'
PRINT ''
PRINT 'Documentation:'
PRINT '- Full Guide: RMS_INTEGRATION_GUIDE.md'
PRINT '- Quick Reference: RMS_QUICK_REFERENCE.md'
PRINT ''
PRINT '??  Remember: Token is auto-managed by the API'
PRINT '   - Valid for 24 hours'
PRINT '   - Auto-generates when needed'
PRINT '   - Auto-retries on expiry'
PRINT ''
PRINT '================================================'
GO

-- ============================================
-- Cleanup Script (Use with caution!)
-- ============================================

/*
-- Uncomment to remove RMS configuration completely
PRINT 'Removing RMS configuration...'

DELETE FROM INTERFACE_SETTINGS 
WHERE INT_TYPE = 'RMS';

PRINT 'RMS configuration removed!'
*/
