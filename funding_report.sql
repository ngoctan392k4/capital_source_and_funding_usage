call fct_funding_daily_prc ('2023-12-15');

select dfs.funding_name as "NGUỒN VỐN - SỬ DỤNG VỐN", ffd.avg_balance_month as "Số dư/ Dự nợ BQ", ffd.balance as "Số dư/ Dự nợ TĐ", ffd.interest_rate as "Lãi suât (%)",
		greatest(ffd.vof_rate, ffd.cof_rate) as " VOF/COF (%)", greatest(ffd.vof_rate, ffd.cof_rate) - ffd.interest_rate as "Margin (%)", 
		ffd.process_dt as "Ngày số liệu"
from fct_funding_daily ffd 
left join dim_funding_structure dfs on dfs.funding_id = ffd.funding_id 
where ffd.process_dt = '2023-12-15'
order by dfs.sortorder; 