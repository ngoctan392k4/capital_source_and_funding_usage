create or replace procedure fct_funding_daily_prc (check_date date)
language plpgsql
as $$
declare
	startMonthday numeric;
	checkDaykey numeric;
	starttime timestamp;
	endtime timestamp;
begin
	-- ---------------------
	-- CREATOR INFORMATION
	-- ---------------------
	-- Creator name: Tan, Huynh Nguyen Ngoc
	-- Created date: 06/24/2025
	-- Purpose of creating procedure: Create funding daily to create capital source - capital use report

	-- ---------------------
	-- UPDATER INFORMATION
	-- ---------------------
	-- Updater name: Tan, Huynh Nguyen Ngoc
	-- Updated date: 06/28/2025
	-- Purpose of updating: Add log_tracking and raise exception if there is an error

	-- ---------------------
	-- SUMMARY PROCESSING FLOW
	-- ---------------------
	-- Step 1: Initialize log_proc and delete table information in the old table
	-- Step 2: Process parameters and initialize variables
	-- Step 3: Execute SQL statements and process logic to add values ​​to the fct_funding_daily table
		-- Step 3.1: Funding source value by type
		-- Step 3.2: Capital value by term
		-- Step 3.3: Capital use value by type
		-- Step 3.4: Capital use value by term
		-- Step 3.5: Debt use value of QH and CV HSRR (no data so all parameters are 0)
		-- Step 3.6: Total capital use value by term
		-- Step 3.7: Total capital use value by type
		-- Step 3.8: Total capital value by term
		-- Step 3.9: Total capital value by type
		-- Step 3.10: Total capital value, and total capital use value
	-- Step 4: Exception handling and logging

	-- ---------------------
	-- STEP DETAILS
	-- ---------------------

	-- Initialize log_proc
	starttime := current_timestamp;
	INSERT INTO public.log_tracking
	(procedure_name, start_time, end_time, is_successful, error_log, rec_created_dt)
	VALUES('fct_funding_daily_prc', starttime, null, false, '', starttime);

	-- Delete data in fct_funding_daily table if table exists
	delete from fct_funding_daily; -- nhớ bỏ cmt chỗ này nha

	-- Calculate first day of month - convert check_date to numeric for faster querying
	startMonthday = to_char(date_trunc('month', check_date), 'YYYYMMDD'):: numeric;
	checkDaykey = to_char(check_date, 'YYYYMMDD')::numeric;

	-- Add information about funding values ​​by type to fct_funding_daily table
	INSERT INTO public.fct_funding_daily
	(day_key, process_dt, funding_id, interest_rate, vof_rate, cof_rate, balance, avg_balance_month)
	select checkDaykey as day_key, check_date as process_dt, x.funding_id_theo_loai_hinh as funding_id, round(x.interest_rate, 2) as interest_rate, round(x.vof_rate, 2) as vof_rate,
			0 as cof_rate, round(x.balance, 0) as balance, round(y.avg_balance_month, 0) as avg_balance_month
	from (
		select fdc.funding_id_theo_loai_hinh, avg(fdc.interest_rate) as interest_rate, avg(fdc.vof_rate) as vof_rate, sum(fdc.balance) as balance
		from fact_dp_customers fdc
		where fdc.daykey = checkDaykey
		group by fdc.funding_id_theo_loai_hinh
	) x
	join (
		select total.funding_id_theo_loai_hinh, avg(total.sum_balance) as avg_balance_month
		from (
			select fdc2.daykey, fdc2.funding_id_theo_loai_hinh, sum(fdc2.balance) as sum_balance
			from fact_dp_customers fdc2
			where fdc2.daykey between startMonthday and checkDaykey
			group by fdc2.daykey, fdc2.funding_id_theo_loai_hinh
		) total
		group by total.funding_id_theo_loai_hinh
	) y on y.funding_id_theo_loai_hinh = x.funding_id_theo_loai_hinh

	union all
	-- Add information about funding values ​​by term to fct_funding_daily table
	select checkDaykey as day_key, check_date as process_dt, x.funding_id_theo_ky_han as funding_id, round(x.interest_rate, 2) as interest_rate, round(x.vof_rate, 2) as vof_rate,
			0 as cof_rate, round(x.balance, 0) as balance, round(y.avg_balance_month, 0) as avg_balance_month
	from (
		select fdc.funding_id_theo_ky_han, avg(fdc.interest_rate) as interest_rate, avg(fdc.vof_rate) as vof_rate, sum(fdc.balance) as balance
		from fact_dp_customers fdc
		where fdc.daykey = checkDaykey
		group by fdc.funding_id_theo_ky_han
	) x
	join (
		select total.funding_id_theo_ky_han, avg(total.sum_balance) as avg_balance_month
		from (
			select fdc2.daykey, fdc2.funding_id_theo_ky_han, sum(fdc2.balance) as sum_balance
			from fact_dp_customers fdc2
			where fdc2.daykey between startMonthday and checkDaykey
			group by fdc2.daykey, fdc2.funding_id_theo_ky_han
		) total
		group by total.funding_id_theo_ky_han
	) y on y.funding_id_theo_ky_han = x.funding_id_theo_ky_han

	union all
	-- Add information about capital usage values ​​by type to fct_funding_daily table
	select checkDaykey as day_key, check_date as process_dt, x.funding_id_theo_loai_hinh as funding_id, round(x.interest_rate, 2) as interest_rate, 0 as vof_rate,
			round(x.cof_rate, 2) as cof_rate, round(x.balance, 0) as balance, round(y.avg_balance_month, 0) as avg_balance_month
	from (
		select flc.funding_id_theo_loai_hinh, avg(flc.interest_rate) as interest_rate, avg(flc.cof_rate) as cof_rate, sum(flc.balance) as balance
		from fact_ln_customers flc
		where flc.daykey = checkDaykey
		group by flc.funding_id_theo_loai_hinh
	) x
	join (
		select total.funding_id_theo_loai_hinh, avg(total.sum_balance) as avg_balance_month
		from (
			select flc2.daykey, flc2.funding_id_theo_loai_hinh, sum(flc2.balance) as sum_balance
			from fact_ln_customers flc2
			where flc2.daykey between startMonthday and checkDaykey
			group by flc2.daykey, flc2.funding_id_theo_loai_hinh
		) total
		group by total.funding_id_theo_loai_hinh
	) y on y.funding_id_theo_loai_hinh = x.funding_id_theo_loai_hinh

	union all
	-- Add information about term values ​​of capital usage to fct_funding_daily table
	select checkDaykey as day_key, check_date as process_dt, x.funding_id_theo_ky_han as funding_id, round(x.interest_rate, 2) as interest_rate, 0 as vof_rate,
			round(x.cof_rate, 2) as cof_rate, round(x.balance, 0) as balance, round(y.avg_balance_month, 0) as avg_balance_month
	from (
		select flc.funding_id_theo_ky_han, avg(flc.interest_rate) as interest_rate, avg(flc.cof_rate) as cof_rate, sum(flc.balance) as balance
		from fact_ln_customers flc
		where flc.daykey = checkDaykey
		group by flc.funding_id_theo_ky_han
	) x
	join (
		select total.funding_id_theo_ky_han, avg(total.sum_balance) as avg_balance_month
		from (
			select flc2.daykey, flc2.funding_id_theo_ky_han, sum(flc2.balance) as sum_balance
			from fact_ln_customers flc2
			where flc2.daykey between startMonthday and checkDaykey
			group by flc2.daykey, flc2.funding_id_theo_ky_han
		) total
		group by total.funding_id_theo_ky_han
	) y on y.funding_id_theo_ky_han = x.funding_id_theo_ky_han;

	-- Add information about the values ​​of using QH debt capital and CV HSRR to the fct_funding_daily table (no data so all parameters are 0)
	INSERT INTO public.fct_funding_daily
	(day_key, process_dt, funding_id, interest_rate, vof_rate, cof_rate, balance, avg_balance_month)
	values
	(checkDaykey, check_date, 19, 0, 0, 0, 0, 0),
	(checkDaykey, check_date, 27, 0, 0, 0, 0, 0),
	(checkDaykey, check_date, 28, 0, 0, 0, 0, 0),
	(checkDaykey, check_date, 29, 0, 0, 0, 0, 0),
	(checkDaykey, check_date, 30, 0, 0, 0, 0, 0),
	(checkDaykey, check_date, 31, 0, 0, 0, 0, 0);

	-- Add information about total value of capital usage by term to fct_funding_daily table
	INSERT INTO public.fct_funding_daily
	(day_key, process_dt, funding_id, interest_rate, vof_rate, cof_rate, balance, avg_balance_month)
	select
		checkDaykey as day_key,
		check_date as process_dt,
		5 as funding_id,
		round(x.interest_rate, 2) as interest_rate,
		0 as vof_rate,
		round(x.cof_rate, 2) as cof_rate, round(x.balance, 0) as balance,
		round(y.avg_balance_month, 0) as avg_balance_month
	from (
		select flc.daykey, 5 as funding_id, avg(flc.interest_rate) as interest_rate, avg(flc.cof_rate) as cof_rate, sum(flc.balance) as balance
		from fact_ln_customers flc
		where flc.daykey = checkDaykey
		group by flc.daykey
	) x
	join (
		select 5 as funding_id, avg(total.sum_balance) as avg_balance_month
		from (
			select flc2.daykey, sum(flc2.balance) as sum_balance
			from fact_ln_customers flc2
			where flc2.daykey between startMonthday and checkDaykey
			group by flc2.daykey
		) total
	) y on y.funding_id = x.funding_id

	union all
	-- Add information about total value of capital used by type to fct_funding_daily table
	select checkDaykey as day_key, check_date as process_dt, 6 as funding_id, round(x.interest_rate, 2) as interest_rate, 0 as vof_rate,
			round(x.cof_rate, 2) as cof_rate, round(x.balance, 0) as balance, round(y.avg_balance_month, 0) as avg_balance_month
	from (
		select flc.daykey, 6 as funding_id, avg(flc.interest_rate) as interest_rate, avg(flc.cof_rate) as cof_rate, sum(flc.balance) as balance
		from fact_ln_customers flc
		where flc.daykey = checkDaykey
		group by flc.daykey
	) x
	join (
		select 6 as funding_id, avg(total.sum_balance) as avg_balance_month
		from (
			select flc2.daykey, sum(flc2.balance) as sum_balance
			from fact_ln_customers flc2
			where flc2.daykey between startMonthday and checkDaykey
			group by flc2.daykey
		) total
	) y on y.funding_id = x.funding_id

	union all
	-- Add information about total value of funding by term to fct_funding_daily table
	select checkDaykey as day_key, check_date as process_dt, 3 as funding_id, round(x.interest_rate, 2) as interest_rate, round(x.vof_rate, 2) as vof_rate,
			0 as cof_rate, round(x.balance, 0) as balance, round(y.avg_balance_month, 0) as avg_balance_month
	from (
		select fdc.daykey, 3 as funding_id, avg(fdc.interest_rate) as interest_rate, avg(fdc.vof_rate) as vof_rate, sum(fdc.balance) as balance
		from fact_dp_customers fdc
		where fdc.daykey = checkDaykey
		group by fdc.daykey
	) x
	join (
		select 3 as funding_id, avg(total.sum_balance) as avg_balance_month
		from (
			select fdc2.daykey, sum(fdc2.balance) as sum_balance
			from fact_dp_customers fdc2
			where fdc2.daykey between startMonthday and checkDaykey
			group by fdc2.daykey
		) total
	) y on y.funding_id = x.funding_id

	union all
	-- Add information about total capital value by type to fct_funding_daily table
	select checkDaykey as day_key, check_date as process_dt, 4 as funding_id, round(x.interest_rate, 2) as interest_rate, round(x.vof_rate, 2) as vof_rate,
			0 as cof_rate, round(x.balance, 0) as balance, round(y.avg_balance_month, 0) as avg_balance_month
	from (
		select fdc.daykey, 4 as funding_id, avg(fdc.interest_rate) as interest_rate, avg(fdc.vof_rate) as vof_rate, sum(fdc.balance) as balance
		from fact_dp_customers fdc
		where fdc.daykey = checkDaykey
		group by fdc.daykey
	) x
	join (
		select 4 as funding_id, avg(total.sum_balance) as avg_balance_month
		from (
			select fdc2.daykey, sum(fdc2.balance) as sum_balance
			from fact_dp_customers fdc2
			where fdc2.daykey between startMonthday and checkDaykey
			group by fdc2.daykey
		) total
	) y on y.funding_id = x.funding_id;


	INSERT INTO public.fct_funding_daily
	(day_key, process_dt, funding_id, interest_rate, vof_rate, cof_rate, balance, avg_balance_month)
	select ffd.day_key, ffd.process_dt, 1 as funding_id, ffd.interest_rate, ffd.vof_rate, ffd.cof_rate, ffd.balance, ffd.avg_balance_month
	from fct_funding_daily ffd
	where ffd.funding_id = 3

	union all
	select ffd.day_key, ffd.process_dt, 2 as funding_id, ffd.interest_rate, ffd.vof_rate, ffd.cof_rate, ffd.balance, ffd.avg_balance_month
	from fct_funding_daily ffd
	where ffd.funding_id = 5;

	-- Update status successful and complete if no errors
	update log_tracking
	set end_time = current_timestamp, is_successful = true
	where start_time = starttime;

	-- Catch errors and raise exceptions with errors for handling
	exception
    when others then
    	update log_tracking
    	set error_log = sqlerrm;
        raise exception 'Đã có lỗi xảy ra: %', sqlerrm;
end;
$$
