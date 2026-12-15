-- ============================================
-- RMS Integration - Database Setup Script
-- Updated for RMS Cloud API Requirements
-- ============================================
-- SINGLE SOURCE OF TRUTH: Token stored in INTERFACE_SETTINGS.TKN
-- ============================================

USE WINCLOUDPMS; -- Change to your database name
GO

-- ============================================
-- Step 1: Check if EXPIRY_DT column exists
-- ============================================
PRINT 'Step 1: Checking EXPIRY_DT column...'

IF NOT EXISTS (
    SELECT * FROM INFORMATION_SCHEMA.COLUMNS 
    WHERE TABLE_NAME = 'INTERFACE_SETTINGS' 
    AND COLUMN_NAME = 'EXPIRY_DT'
)
BEGIN
    PRINT '??  Adding EXPIRY_DT column to INTERFACE_SETTINGS table...'
    
    ALTER TABLE INTERFACE_SETTINGS 
    ADD EXPIRY_DT DATETIME NULL;
    
    PRINT '? EXPIRY_DT column added successfully'
END
ELSE
BEGIN
    PRINT '? EXPIRY_DT column already exists'
END
GO

-- ============================================
-- Step 2: Insert RMS Configuration
-- ============================================
PRINT ''
PRINT 'Step 2: RMS Configuration Setup'
PRINT '================================================'

-- RMS Cloud API Configuration
-- Auth URL: https://restapi8.rmscloud.com/authToken

DECLARE @CompanyId VARCHAR(50) = 'WS';  -- ? Change to your Company ID

-- Check if RMS config exists
IF NOT EXISTS (SELECT 1 FROM INTERFACE_SETTINGS WHERE P_CM_ID = @CompanyId AND INT_TYPE = 'RMS')
BEGIN
    INSERT INTO INTERFACE_SETTINGS (
        P_CM_ID,
        INT_TYPE,
        APP_ID,           -- AgentId (e.g., 1243)
        APP_SEC_KEY,      -- AgentPassword (e.g., 'reh!td7wDgm')
        CENTER_ID,        -- ClientId (e.g., 11281)
        CHANNEL_CODE,     -- ClientPassword (e.g., '6k!Dp$N4')
        VEND_TYPE,        -- 'TRAIN' for training database, 'PROD' for production
        TKN,              -- Token (auto-managed by API)
        EXPIRY_DT,        -- Token expiry date from RMS (auto-managed)
        U_DT              -- Last update date
    )
    VALUES (
        @CompanyId,       -- Company ID
        'RMS',            -- Interface Type
        '1243',           -- APP_ID = AgentId
        'reh!td7wDgm',    -- APP_SEC_KEY = AgentPassword
        '11281',          -- CENTER_ID = ClientId
        '6k!Dp$N4',       -- CHANNEL_CODE = ClientPassword
        'TRAIN',          -- VEND_TYPE = Use training database
        NULL,             -- TKN = Token (will be generated)
        NULL,             -- EXPIRY_DT = Expiry date (will be set by API)
        NULL              -- U_DT = Last update
    );
    
    PRINT '? RMS configuration inserted successfully'
    PRINT '   Company ID: ' + @CompanyId
    PRINT '   AgentId: 1243'
    PRINT '   ClientId: 11281'
    PRINT '   UseTrainingDatabase: true'
END
ELSE
BEGIN
    PRINT '??  RMS configuration already exists for Company ID: ' + @CompanyId
    PRINT ''
    PRINT 'Current configuration:'
    
    SELECT 
        P_CM_ID as CompanyId,
        APP_ID as AgentId,
        CENTER_ID as ClientId,
        VEND_TYPE as DatabaseType,
        CASE WHEN TKN IS NULL OR TKN = '' THEN 'Not Generated' ELSE 'Generated' END as TokenStatus,
        EXPIRY_DT as TokenExpiryDate,
        CASE 
            WHEN EXPIRY_DT IS NULL THEN 'Never Generated'
            WHEN EXPIRY_DT < GETDATE() THEN 'Expired'
            ELSE 'Valid'
        END as TokenValidity
    FROM INTERFACE_SETTINGS 
    WHERE P_CM_ID = @CompanyId AND INT_TYPE = 'RMS';
    
    PRINT ''
    PRINT 'To update configuration, use the UPDATE section below.'
END
GO

-- ============================================
-- Step 3: Update Existing Configuration (if needed)
-- ============================================
PRINT ''
PRINT 'Step 3: Update Configuration (Optional)'
PRINT '================================================'

/*
-- Uncomment and update values as needed:

UPDATE INTERFACE_SETTINGS 
SET 
    APP_ID = '1243',            -- AgentId
    APP_SEC_KEY = 'reh!td7wDgm', -- AgentPassword
    CENTER_ID = '11281',         -- ClientId
    CHANNEL_CODE = '6k!Dp$N4',   -- ClientPassword
    VEND_TYPE = 'TRAIN'          -- 'TRAIN' or 'PROD'
    -- Don't update TKN, EXPIRY_DT, U_DT - they're auto-managed
WHERE 
    P_CM_ID = 'WS' 
    AND INT_TYPE = 'RMS';

PRINT 'RMS configuration updated successfully ?'
*/

GO

-- ============================================
-- Step 4: Verify Configuration
-- ============================================
PRINT ''
PRINT 'Step 4: Configuration Verification'
PRINT '================================================'

SELECT 
    P_CM_ID as CompanyId,
    INT_TYPE as InterfaceType,
    APP_ID as AgentId,
    CASE WHEN LEN(APP_SEC_KEY) > 0 THEN '****** (Set)' ELSE 'Not Set' END as AgentPassword,
    CENTER_ID as ClientId,
    CASE WHEN LEN(CHANNEL_CODE) > 0 THEN '****** (Set)' ELSE 'Not Set' END as ClientPassword,
    CASE VEND_TYPE 
        WHEN 'TRAIN' THEN 'Training Database'
        WHEN 'PROD' THEN 'Production Database'
        ELSE VEND_TYPE 
    END as DatabaseType,
    CASE WHEN TKN IS NULL OR TKN = '' THEN 'Not Generated Yet' ELSE 'Generated' END as TokenStatus,
    EXPIRY_DT as TokenExpiryDate,
    CASE 
        WHEN EXPIRY_DT IS NULL THEN 'Token not generated yet'
        WHEN EXPIRY_DT < GETDATE() THEN 'Expired - Will auto-generate on next API call'
        ELSE 'Valid - Expires at ' + CONVERT(VARCHAR, EXPIRY_DT, 120)
    END as TokenValidity,
    U_DT as LastUpdated
FROM INTERFACE_SETTINGS 
WHERE INT_TYPE = 'RMS';

GO

-- ============================================
-- Step 5: RMS Token Flow Explanation
-- ============================================
PRINT ''
PRINT 'Step 5: RMS Token Flow (Mandatory)'
PRINT '================================================'
PRINT ''
PRINT 'SINGLE SOURCE OF TRUTH: INTERFACE_SETTINGS.TKN'
PRINT ''
PRINT '1. API reads token from INTERFACE_SETTINGS.TKN'
PRINT '2. If TKN is NULL/empty OR EXPIRY_DT < NOW():'
PRINT '   ? Call RMS authToken API'
PRINT '   ? Parse response: token + expiryDate'
PRINT '   ? UPDATE INTERFACE_SETTINGS.TKN with new token'
PRINT '   ? UPDATE INTERFACE_SETTINGS.EXPIRY_DT with expiry date'
PRINT '   ? Re-read token from INTERFACE_SETTINGS.TKN'
PRINT '3. Use ONLY the token read from database'
PRINT '4. Never store token in memory/cache/static variables'
PRINT ''
PRINT '================================================'

GO

-- ============================================
-- Step 6: Test Queries
-- ============================================
PRINT ''
PRINT 'Step 6: Test Queries'
PRINT '================================================'

-- Query to check token status
PRINT 'Use this query to check token status:'
PRINT ''
PRINT 'SELECT '
PRINT '    P_CM_ID as CompanyId,'
PRINT '    TKN as Token,'
PRINT '    EXPIRY_DT as ExpiryDate,'
PRINT '    U_DT as LastUpdated,'
PRINT '    CASE '
PRINT '        WHEN TKN IS NULL OR TKN = '''' THEN ''No Token'''
PRINT '        WHEN EXPIRY_DT IS NULL THEN ''No Expiry Set'''
PRINT '        WHEN EXPIRY_DT < GETDATE() THEN ''Expired'''
PRINT '        ELSE ''Valid'''
PRINT '    END as TokenStatus,'
PRINT '    CASE '
PRINT '        WHEN EXPIRY_DT > GETDATE() THEN DATEDIFF(HOUR, GETDATE(), EXPIRY_DT)'
PRINT '        ELSE 0'
PRINT '    END as RemainingHours'
PRINT 'FROM INTERFACE_SETTINGS '
PRINT 'WHERE INT_TYPE = ''RMS'';'

GO

-- ============================================
-- Step 7: Manual Token Management (Advanced)
-- ============================================
PRINT ''
PRINT 'Step 7: Manual Token Management (Testing Only)'
PRINT '================================================'

/*
-- Clear token (force new generation on next API call):
UPDATE INTERFACE_SETTINGS 
SET 
    TKN = NULL, 
    EXPIRY_DT = NULL,
    U_DT = NULL
WHERE INT_TYPE = 'RMS' AND P_CM_ID = 'WS';

-- Force token expiry (for testing):
UPDATE INTERFACE_SETTINGS 
SET EXPIRY_DT = DATEADD(DAY, -1, GETDATE())  -- Set to yesterday
WHERE INT_TYPE = 'RMS' AND P_CM_ID = 'WS';

-- View current token details:
SELECT 
    TKN as Token,
    EXPIRY_DT as ExpiryDate,
    CASE 
        WHEN EXPIRY_DT IS NULL THEN 'No Expiry'
        WHEN EXPIRY_DT < GETDATE() THEN 'Expired'
        ELSE 'Valid for ' + CAST(DATEDIFF(HOUR, GETDATE(), EXPIRY_DT) AS VARCHAR) + ' hours'
    END as Status
FROM INTERFACE_SETTINGS 
WHERE INT_TYPE = 'RMS' AND P_CM_ID = 'WS';
*/

GO

-- ============================================
-- Step 8: RMS Auth API Details
-- ============================================
PRINT ''
PRINT 'Step 8: RMS Auth API Details'
PRINT '================================================'
PRINT ''
PRINT 'Auth URL: https://restapi8.rmscloud.com/authToken'
PRINT ''
PRINT 'Request Payload (exact):'
PRINT '{'
PRINT '  "agentId": 1243,'
PRINT '  "agentPassword": "reh!td7wDgm",'
PRINT '  "clientId": 11281,'
PRINT '  "clientPassword": "6k!Dp$N4",'
PRINT '  "useTrainingDatabase": true,'
PRINT '  "moduleType": ["PointofSale"]'
PRINT '}'
PRINT ''
PRINT 'Response:'
PRINT '{'
PRINT '  "token": "string",'
PRINT '  "expiryDate": "yyyy-MM-dd HH:mm:ss"'
PRINT '}'
PRINT ''
PRINT '================================================'

GO

-- ============================================
-- Setup Complete!
-- ============================================
PRINT ''
PRINT '================================================'
PRINT '?? RMS Integration Database Setup Complete!'
PRINT '================================================'
PRINT ''
PRINT 'Configuration Summary:'
PRINT '? EXPIRY_DT column verified/added'
PRINT '? RMS configuration inserted/verified'
PRINT '? Credentials mapped to correct columns'
PRINT ''
PRINT 'Column Mapping:'
PRINT '  APP_ID        = AgentId (1243)'
PRINT '  APP_SEC_KEY   = AgentPassword'
PRINT '  CENTER_ID     = ClientId (11281)'
PRINT '  CHANNEL_CODE  = ClientPassword'
PRINT '  VEND_TYPE     = Database Type (TRAIN/PROD)'
PRINT '  TKN           = Token (auto-managed)'
PRINT '  EXPIRY_DT     = Token expiry (auto-managed)'
PRINT ''
PRINT 'Next Steps:'
PRINT '1. Start the API application'
PRINT '2. Test: GET /api/RMS/TokenStatus'
PRINT '3. Test: POST /api/RMS/RoomSearch'
PRINT ''
PRINT '??  IMPORTANT:'
PRINT '   Token MUST be read from INTERFACE_SETTINGS.TKN'
PRINT '   Never store token in memory/cache/static variables'
PRINT '   Always re-read after generating new token'
PRINT ''
PRINT '================================================'
GO
