==============================================================
-- Data cleansing for CRM_CUST_INFO 
==============================================================
--check for nulls or duplicates in primary key
-- expectation: no result 

select cst_id, count (*)
from silver.crm_cust_info
group by cst_id
having count (*) > 1 or cst_id is null 

-- check for unwanted spaces in firstname 
-- expectation= no results 
select cst_firstname
from silver.crm_cust_info
where cst_firstname != trim(cst_firstname)

-- check for unwanted spaces in lastname
-- expectation= no results 
select cst_lastname
from silver.crm_cust_info
where cst_lastname != trim(cst_lastname)

-- check for unwanted spaces in gender
-- expectation= no results 
select cst_gndr
from silver.crm_cust_info
where cst_gndr != trim(cst_gndr)

--data standardization & consistency 

select distinct cst_gndr
from silver.crm_cust_info

select distinct cst_martital_status
from silver.crm_cust_info
====================================================================================
select * from silver.crm_cust_info
====================================================================================

  
====================================================================================
Data Quality checks for CRM_PRD_INFO
===================================================================================
  --check for nulls or duplicates in primary key 
--expectation: no result 
select prd_id, count (*) 
from silver.crm_prd_info
group by prd_id 
having count (*) >1 or prd_id is null 
--check for unwanted spaces
--expectation: no result 
select prd_nm 
from silver.crm_prd_info
where prd_nm != trim(prd_nm) 
--check nulls or negative numbers 
--expectation: no results 
select prd_cost 
from silver.crm_prd_info
where prd_cost is null or prd_cost <0 
--data standardization and consistency 
select distinct prd_line 
from silver.crm_prd_info
--check for invalid date orders 
select * 
from silver.crm_prd_info 
where prd_end_dt< prd_start_dt
=================================================================
select * from silver.crm_prd_info 
=================================================================
=================================================================
Data quality checks for CRM_SALES_DETAILS 
=================================================================
--check for invalid dates 
where sls_order_dt >sls_ship_dt or sls_order_dt > sls_due_dt
--check invalida dates for ship date 
select 
nullif (sls_ship_dt,0) as sls_ship_dt
from silver.crm_sales_details
where sls_ship_dt<=0 
or len(sls_ship_dt) !=8 
or sls_ship_dt >20500101 or sls_ship_dt <19000101
--check invalida dates for due  date 
select 
nullif (sls_due_dt,0) as sls_due_dt
from silver.crm_sales_details
where sls_due_dt<=0 
or len(sls_due_dt) !=8 
or sls_due_dt >20500101 or sls_due_dt <19000101
--check for imvalid date orders 
select * 
from silver.crm_sales_details 
where sls_order_dt> sls_ship_dt or sls_order_dt>sls_due_dt
--check data consitency: for sales, quantity and price
-- Sales = quantity *price 
--values must not be null, zero or negative 
select distinct
sls_sales 
sls_quantity, 
sls_price   
from silver.crm_sales_details 
where sls_sales!= sls_quantity * sls_price 
or sls_sales <=0 or sls_quantity <=0 or sls_price <= 0 
or sls_sales is null or sls_quantity is null or sls_price is null 
===============================================================================
select * from silver.crm_sales_details
===============================================================================
Data quality checks for ERP_AZ12
==============================================================================
--identify out of range dates 
select distinct 
bdate 
from silver.erp_cust_az12
where bdate < '1924-01-01' or bdate > getdate () 
--data standardization & consistency 
select distinct gen
from silver.erp_cust_az12
------------------------------------------------------------------------------
select * from silver.erp_cust_az12
------------------------------------------------------------------------------


