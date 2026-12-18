-- Distribution template only. Original plaintext passwords are excluded.
-- Optional classroom example for the SYSTEM schema. Not used by the Nabta installer.
SET ECHO OFF
SET VERIFY OFF
SET DEFINE ON
ACCEPT clerk_pwd CHAR PROMPT 'Enter clerk_pwd (letters and digits only): ' HIDE
ACCEPT manager_pwd CHAR PROMPT 'Enter manager_pwd (letters and digits only): ' HIDE
ACCEPT report_pwd CHAR PROMPT 'Enter report_pwd (letters and digits only): ' HIDE

-- 1. Create Local Roles (No C## prefix inside a PDB)
CREATE ROLE wms_clerk_role;
CREATE ROLE wms_manager_role;
CREATE ROLE wms_readonly_role;

-- 2. Create Local Database Users
CREATE USER wms_clerk_user   IDENTIFIED BY "&clerk_pwd";
CREATE USER wms_manager_user IDENTIFIED BY "&manager_pwd";
CREATE USER wms_report_user  IDENTIFIED BY "&report_pwd";

-- 3. Allow Users to Connect to Database
GRANT CREATE SESSION TO wms_clerk_user, wms_manager_user, wms_report_user;

-- 4. Grant Privileges on Project Tables & Views (Schema: SYSTEM)
GRANT SELECT, INSERT, UPDATE ON SYSTEM.INVENTORY_BALANCES TO wms_clerk_role;
GRANT SELECT, INSERT         ON SYSTEM.INVENTORY_TRANSACTIONS TO wms_clerk_role;
GRANT SELECT                 ON SYSTEM.VW_INVENTORY_BY_WAREHOUSE TO wms_clerk_role;

GRANT SELECT, INSERT, UPDATE, DELETE ON SYSTEM.PRODUCTS TO wms_manager_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON SYSTEM.WAREHOUSES TO wms_manager_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON SYSTEM.SALES_ORDERS TO wms_manager_role;
GRANT SELECT                         ON SYSTEM.VW_WAREHOUSE_UTILIZATION TO wms_manager_role;

GRANT SELECT ON SYSTEM.VW_INVENTORY_BY_WAREHOUSE TO wms_readonly_role;
GRANT SELECT ON SYSTEM.VW_LOW_STOCK_REPORT TO wms_readonly_role;

-- 5. Assign Roles to Users
GRANT wms_clerk_role    TO wms_clerk_user;
GRANT wms_manager_role  TO wms_manager_user;
GRANT wms_readonly_role TO wms_report_user;

-- 6. Revoke Example (Enforcing Least Privilege)
-- Revoke DELETE privilege from the role (where it was originally granted)
REVOKE DELETE ON SYSTEM.WAREHOUSES FROM wms_manager_role;
UNDEFINE clerk_pwd
UNDEFINE manager_pwd
UNDEFINE report_pwd
SET DEFINE OFF
