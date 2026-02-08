/*
================================================================================
Stored Procedure: Load Silver Layer (Bronze -> Silver)
================================================================================
Script Purpose:
This stored procedure perfores the ETL (Extract, Transform, Load) peocess to
populate the 'silver' schems tables from the 'bronze' schema.
Actions Performed:
. Truncates Silver tables.
. Inserts transformed and cleansed data from Bronze into Silver tables.

Parameters:
None.
This stored procedure does not accept any parameters or return any values.

Usage Example:
EXEC Silver.load_silver;
================================================================================
*/
Create or alter procedure silver.load_silver as
Begin 
	Declare @start_time datetime, @end_time datetime, @batch_start_time datetime, @batch_end_time datetime; 
	Begin try 
		set @batch_start_time = getdate (); 
		print '====================================================='; 
		print 'Loading Silver Layer' ; 
		print '====================================================='; 

		print '-----------------------------------------------------'; 
		print ' Loading CRM Tables'; 
		print '-----------------------------------------------------'; 
		--loading silver.crm_cust_info 
		set @start_time = getdate (); 
		print '>> truncating table : Silver.crm_cust_info' 
		truncate table silver.crm_cust_info; 
		print '>> Inserting data into: silver.crm_cust_info' 
		insert into silver.crm_cust_info (
			cst_id, 
			cst_key, 
			cst_firstname, 
			cst_lastname, 
			cst_martital_status, 
			cst_gndr, 
			cst_create_date
		)
		select 
			cst_id, 
			cst_key, 
			trim (cst_firstname) as cst_firstname, 
			trim(cst_lastname) as cst_lastname,  
			case when upper (trim(cst_martital_status)) ='M' then 'Married' 
				when upper(trim(cst_martital_status))= 'S' then 'single' 
				else 'n/a' 
			end as cst_marital_status, 
			case when upper (trim (cst_gndr)) = 'F' then 'Female' 
				when upper (trim (cst_gndr))   ='M' then 'Male' 
				else 'n/a'
			end as cst_gndr, 
			cst_create_date
		from (
			select *, ROW_NUMBER () over (partition by cst_id order by cst_create_date desc) as flag 
			from bronze.crm_cust_info
		)t 
		where flag = 1 
		set @end_time = getdate (); 
		print '>> Load Duration:' + cast (datediff (second, @start_time, @end_time) as nvarchar) + ' seconds)'; 
		print '------------------------' 

		--Loading silver.crm_prd_info 
		set @start_time= getdate (); 
		print '>> truncating table : Silver.crm_prd_info' 
		truncate table silver.crm_prd_info; 
		print '>> Inserting data into: silver.crm_prd_info' 
		insert into silver.crm_prd_info(
			prd_id, 
			cat_id, 
			prd_key, 
			prd_nm, 
			prd_cost, 
			prd_line, 
			prd_start_dt, 
			prd_end_dt
		)
		select 
			prd_id,  
			replace (substring(prd_key,1, 5), '-', '_') as cat_id, 
			substring(prd_key, 7, len(prd_key)) as prd_key, 
			prd_nm, 
			isnull(prd_cost, 0) as prd_cost,  
			case when upper(trim(prd_line)) ='M' then 'Mountain' 
				when upper(Trim(prd_line)) = 'R' then 'Road'
				when upper(trim(prd_line))= 'S' then 'Other Sales' 
				when upper(trim(prd_line))= 'T' then 'Touring' 
				else 'n/a' 
			End as prd_line, 
			cast(prd_start_dt as date) as prd_start_date, 
			cast (lead(prd_start_dt) over (partition by prd_key order by prd_start_dt)-1 as date ) as prd_end_dt
		from bronze.crm_prd_info
		set @end_time =getdate (); 
		print '>> Load durarion : ' + cast(datediff (second, @start_time, @end_time) as nvarchar)+ ' seconds'; 
		print '>>--------------------'; 

		-- CRM.SALES_DETAILS 
		set @start_time = getdate (); 
		print '>> truncating table : Silver.crm_sales_details' 
		truncate table silver.crm_sales_details; 
		print '>> Inserting data into: silver.crm_cust_info' 
		insert into silver.crm_sales_details (
			sls_ord_num, 
			sls_prd_key, 
			sls_cust_id, 
			sls_order_dt, 
			sls_ship_dt, 
			sls_due_dt, 
			sls_sales, 
			sls_quantity, 
			sls_price
		)
		select 
			sls_ord_num, 
			sls_prd_key, 
			sls_cust_id, 
			case when sls_order_dt =0 or len (sls_order_dt) !=8 then null 
				else cast (cast (sls_order_dt as varchar) as date) 
			end as sls_order_dt,  
			case when sls_ship_dt =0 or len (sls_ship_dt) !=8 then null 
				else cast (cast (sls_ship_dt as varchar) as date) 
			end as sls_ship_dt, 
			case when sls_due_dt =0 or len (sls_due_dt) !=8 then null 
				else cast (cast (sls_due_dt as varchar) as date) 
			end as sls_due_dt, 
			case
				when sls_sales is null  or sls_sales <=0 or sls_sales != sls_quantity * abs (sls_price)  then sls_quantity * abs (sls_price)
				else sls_sales 
			end as sls_sales,   
			sls_quantity, 
			case 
				when sls_price  is null or sls_price <=0 then sls_sales/ nullif(sls_quantity, 0) 
				else sls_price 
			end as sls_price
		from bronze.crm_sales_details
		set @end_time =getdate (); 
		print '>> Load Duration: ' + cast(datediff (second, @start_time, @end_time) as nvarchar) + ' seconds'; 
		print '>>--------------------'; 

		--ERP_cust_AZ12
		set @start_time = getdate (); 
		print '>> truncating table : Silver.erp_cust_az12' 
		truncate table silver.erp_cust_az12; 
		print '>> Inserting data into: Silver.erp_cust_az12' 
		insert into silver.erp_cust_az12 (cid, bdate, gen) 
		select 
			case when cid like 'NAS%' then substring (cid, 4, len(cid))
				else cid
			end as cid, 
			case when bdate > getdate () then null 
				else bdate 
			end as bdate, 
			case when upper (trim (gen)) in ('F', 'FEMALE') then 'Female' 
				when upper (trim(gen)) in ('M','MALE') then 'Male' 
				else 'n/a' 
			end as gen  
		from bronze.erp_cust_az12
		set @end_time =getdate (); 
		print '>> Load duration: ' + cast(datediff (second, @start_time, @end_time) as nvarchar ) + 'seconds'; 
		print '>>--------------------'; 

		--ERP_LOC_A101
		set @start_time = getdate (); 
		print '>> truncating table : Silver.erp_loc_a101' 
		truncate table silver.erp_loc_a101; 
		print '>> Inserting data into: Silver.erp_loc_a101' 
		insert silver.erp_loc_a101 (
			cid, 
			cntry
		) 
			select replace (cid, '-', '') as cid , 
			case when  trim(cntry) = 'DE' then 'Germany' 
				when trim(cntry) in ('USA', 'US') then 'United States' 
				when trim(cntry) = '' or cntry is null then 'n/a' 
				else trim(cntry) 
			end as cntry 
		from bronze.erp_loc_a101
		set @end_time = getdate (); 
		print '>> Load Duration: ' + cast( datediff (Second, @start_time, @end_time) as nvarchar) + ' Seconds'; 
		print '>>--------------------'
		--ERP_PX_CAT_G1V2
		set @start_time = getdate (); 
		print '>> truncating table : Silver.erp_px_cat_g1v2' 
		truncate table silver.erp_px_cat_g1v2; 
		print '>> Inserting data into: Silver.erp_px_cat_g1v2'
		insert silver.erp_px_cat_g1v2 ( 
			id, 
			cat, 
			subcat, 
			maintenance
			) 
		select 
			id, 
			cat, 
			subcat, 
			maintenance
		from bronze.erp_px_cat_g1v2
		set @end_time = getdate (); 
		print '>> Load Duration: ' + cast( datediff (Second, @start_time, @end_time) as nvarchar) + ' Seconds'; 
		print '>>--------------------'
		set @batch_end_time= getdate (); 
		print '============================================' 
		print 'Loading Silver layer is completed' 
		print '   - Total Load Duration: '+ cast (datediff( second, @batch_start_time, @batch_end_time) as nvarchar)+ 'seconds'; 
		print '============================================' 	end try 
	begin catch 
		print '=========================================='
		print 'error occured during loading bronze layer' 
		print 'error message' + error_message(); 
		print 'error message' +  cast (error_number () as nvarchar); 
		print 'error message' + cast (error_state () as nvarchar); 
		print '=========================================='
	end catch 
end 
