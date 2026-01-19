# CAPITAL USAGE REPORT
# Table of Contents 
- [CAPITAL USAGE REPORT](#capital-usage-report)
- [Table of Contents](#table-of-contents)
  - [❓ Problem Description](#-problem-description)
    - [Overview](#overview)
    - [Data Description](#data-description)
      - [Input](#input)
      - [Output](#output)
  - [⚙️ Solution Design](#️-solution-design)
    - [Calculation](#calculation)
    - [Data Modeling Steps](#data-modeling-steps)
    - [Performance Optimization](#performance-optimization)
  - [📝 How to run](#-how-to-run)

## ❓ Problem Description
### Overview
- Banks need a Capital Usage Report to monitor how funding sources (deposits) are controled and how capital is used (loans) daily.

### Data Description
#### Input
- **Table Fact Loan Customer**: This table contains information about capital usage (loans). 

    | Column Name   | Description                 |
    | ------------- | --------------------------- |
    | process_dt    | Transaction processing date |
    | account_id    | Loan account ID    |
    | account_type  | Account type                |
    | customer_id   | Customer ID         |
    | customer_type | Individual or Corporate     |
    | interest_rate | Loan interest rate          |
    | cof_rate      | Cost of funds               |
    | balance       | Outstanding loan balance    |
    | open_date     | Loan opening date           |
    | maturity_date | Loan maturity date          |
    | close_date    | Loan closing date           |


<img src="./assets/fact_ln_customer.png" width="600"></img>

- **Table Fact Deposit Customer**: This table contains information about capital sources (deposits).

    | Column Name   | Description                 |
    | ------------- | --------------------------- |
    | process_dt    | Transaction processing date |
    | account_id    | Deposit account ID  |
    | account_type  | Account type                |
    | customer_id   | Customer ID         |
    | customer_type | Individual or Corporate     |
    | interest_rate | Deposit interest rate       |
    | vof_rate      | Value of funds              |
    | balance       | Deposit balance             |
    | open_date     | Deposit opening date        |
    | maturity_date | Deposit maturity date       |
    | close_date    | Deposit closing date        |

<img src="./assets/fact_dp_customer.png" width="600"></img>

#### Output
Report on capital sources and use of funds:

<img src="./assets/report.png" width="600"></img><br/><br/>
Interactive Dashboard for monitoring:

<img src="./assets/dashboard.png" width="600"></img>

## ⚙️ Solution Design
### Calculation
- Average Balance/Debit Balance: Average balance from the beginning of the month to the time of inspection
  - Classification
    - Calculate the total daily balance by classification (a)
    - Calculate the total (a) / number of days - use the avg() function group by classification
  - Total Average Balance/Debit Balance
    - Group by day and calculate as above

- Average Balance/Debit Balance: Balance at the time of inspection
  - Level 1 calculation: Group by day and calculate the average avg()

- Interest Rate: Average interest_rate
  - Level 1 calculation: Group by day and calculate the average avg()

- VOF/COF: Average VOF_rate or Average COF_rate
  - Level 1 calculation: Group by day and calculate the average avg()

- Margin = Interest Rate - VOF or COF
- Date: Inspection date

**How to calculate the term of funds (deposits)**
  - Number of months with a lower limit: (30 * (number of months - 1)) + 16 <= number of deposit days <= (30 * number of months) + 15
  - For a term of 1-3 weeks, test 1-21 and 1-22 respectively against the report to determine the exact term duration.

### Data Modeling Steps
1. Create dimension table **dim_funding_structure** to defines the hierarchical structure of the report
   
    | Column            | Description               |
    | ----------------- | ------------------------- |
    | funding_id        | Unique ID                 |
    | funding_code      | Business code             |
    | funding_name      | Display name              |
    | parent_funding_id | Parent node for hierarchy |
    | funding_level     | Hierarchy level           |
    | sortorder         | Display order in report   |

2. Enhance fact tables including **fact_ln_customers** and **fact_dp_customer**
- Use the columns as in the input.
- Add a daykey column at the beginning - because checking numbers will speed up processing compared to checking dates/strings.
- Add two more funding type columns:
  - funding_theo_ky_han: based on maturity_date and open_date to determine the term.
  - funding_theo_loai_hinh: based on whether it is a personal or business account.

3. Import input data from the two files "fact_ln_customer" and "fact_dp_customer" into the corresponding tables in the database.
    - Convert date format in the two input files to YYYY-MM-DD to ensure accurate import into the PostgreSQL database.

4. Update information in columns daykey, funding_theo_ky_han and funding_theo_loai_hinh

5. Create table fct_funding_daily
    - Số dư/ dư nợ BQ: Average balance from the beginning of the month to the time of inspection
    - Số dư/ dư nợ TĐ: Balance at the time of inspection
    - Lái suất: Average interest rate
    - VOF/ COF: Average VOF rate or Average COF rate
    - Margin: Since it can be calculated using interest rates and VOF/COF, it does not need to be included in the table
    - Ngày số liệu:Inspection date

6. Create Stored Procedure fct_funding_daily_prc
- Extract data from loan and deposit fact tables
- Calculate daily metrics per funding structure
- Aggregate from lower levels to higher levels using hierarchy
- Use UNION ALL to merge detailed and aggregated data
- Support backdated execution
  - Input parameter: reporting date 
  - Delete existing data for that date
  - Recalculate and reload data
- Logging and Error handling:
  - Record execution status in a log table:

    | Column         | Description            |
    | -------------- | ---------------------- |
    | procedure_name | Name of procedure      |
    | start_time     | Execution start        |
    | end_time       | Execution end          |
    | is_successful  | Execution status       |
    | error_log      | Error message (if any) |
    | rec_created_dt | Log creation timestamp |

- Use EXCEPTION handling to capture and log errors

7. Create a query to get the report as the BAOCAO template.

### Performance Optimization
- Create indexes on frequently used columns in input tables including daykey, funding_id_theo_ky_han, and funding_id_theo_loai_hinh
- Optimize joins and grouping logic to ensure fast execution

## 📝 How to run
1. Run ```funding_input.sql```
2. Import data into corresponding tables
3. Run ```fct_funding_daily_proc.sql```
4. Run ```funding_report.sql```. Change the date **'2023-12-15'** into any date we want to check