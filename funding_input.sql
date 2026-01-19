create database nguonvon_sudungvon;

create table dim_funding_structure(
	funding_id serial primary key,
	funding_code varchar(10),
	funding_name varchar(255),
	parent_fuding_id int,
	funding_level int,
	sortorder int
); 

create table fact_ln_customers(
	daykey numeric,
	process_dt date,
	account_id serial,
	account_type varchar(255),
	customer_id serial, 
	customer_type varchar(255),
	interest_rate numeric,
	cof_rate numeric,
	balance	numeric,
	open_date date, 
	maturity_date date,
	close_date date, 
	funding_id_theo_ky_han serial,
	funding_id_theo_loai_hinh serial
);

create table fact_dp_customers(
	daykey numeric,
	process_dt date,
	account_id serial,
	account_type varchar(255),
	customer_id serial, 
	customer_type varchar(255),
	interest_rate numeric,
	vof_rate numeric,
	balance	numeric,
	open_date date, 
	maturity_date date,
	close_date date, 
	funding_id_theo_ky_han serial,
	funding_id_theo_loai_hinh serial
);

-- Update value cho cột daykey của bảng fact_dp_customers để truy vấn nhanh hơn
update fact_dp_customers 
set daykey = to_char(process_dt, 'YYYYMMDD')::numeric;

-- Update value cho cột daykey của bảng fact_ln_customers để truy vấn nhanh hơn
update fact_ln_customers 
set daykey = to_char(process_dt, 'YYYYMMDD')::numeric;

-- Update value cho cột funding_theo_loai_hinh
update fact_dp_customers 
set funding_id_theo_loai_hinh = case when account_type = 'Individual' then 18 else 17 end;

-- Update value cho cột funding_theo_loai_hinh
update fact_ln_customers 
set funding_id_theo_loai_hinh = case when customer_type = 'Individual' then 33 else 32 end;

-- Update value cho cột funding_theo_ky_han
update fact_dp_customers 
set funding_theo_ky_han = 
		case 
			-- số tháng kỳ hạn có chặn dưới : (30*(số tháng - 1) ) + 16 <= số ngày gửi <= (30 * số tháng) + 15
			-- với kỳ hạn 1-3W cần thử lần lượt 1-21; 1-22 so với báo cáo để xác định tgian chính xác của kỳ hạn	
			when (maturity_date - open_date = 0 or maturity_date - open_date is null) then 7 -- không kỳ hạn
			when maturity_date - open_date between 1 and 24 then 8 -- kỳ hạn 1-3W
			when maturity_date - open_date between 25 and 165 then 9 -- kỳ hạn 1-5 months
			when maturity_date - open_date between 166 and 195 then 10 -- kỳ hạn 6 months
			when maturity_date - open_date between 196 and 225 then 11 -- kỳ hạn 7 months
			when maturity_date - open_date between 226 and 345 then 12 -- kỳ hạn 8-11 months
			when maturity_date - open_date between 346 and 375 then 13 -- kỳ hạn 12 months
			when maturity_date - open_date between 376 and 405 then 14 -- kỳ hạn 13 months
			when maturity_date - open_date between 406 and 705 then 15 -- kỳ hạn 14-23 months
			-- when maturity_date - open_date between 706 and 1095 then 16 -- kỳ hạn 24-36 months
			else 16
		end ;

-- Update value cho cột funding_theo_ky_han
update fact_ln_customers 
set funding_theo_ky_han = 
		case 
			when account_type = 'CV CCSTK' then 20
			when account_type = 'CV VND LS USD' then 21
			when account_type = 'CV THONG THUONG' then case 
				when maturity_date - open_date <= 365 then 22 -- CV ngắn hạn 
				when maturity_date - open_date between 361 and 1825 then 23 -- CV trung hạn  
				when maturity_date - open_date between 1826 and 3650 then 24 -- CV dài hạn <= 120T
				when maturity_date - open_date between 3651 and 5475 then 25 -- CV dài hạn <= 180T
				--when maturity_date - open_date between 5476 and 7300 then 26
				else 26 -- CV dài hạn > 180T
			end
		end;


-- Tạo bảng fct_funding_daily để tạo báo cáo
create table fct_funding_daily (
        day_key numeric null,
        process_dt date null,
        funding_id int8 not null,
        interest_rate numeric null,
        vof_rate numeric null,
        cof_rate numeric null,
        balance int8 null,
        avg_balance_month int8 null
);

-- Tạo bảng log_tracking để ghi nhận lỗi
create table log_tracking (
    procedure_name   varchar(255) not null,
    start_time       timestamp not null default current_timestamp,
    end_time         timestamp,
    is_successful    boolean not null default false,
    error_log        text,
    rec_created_dt   timestamp default current_timestamp
);
