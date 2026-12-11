-- Exploratory Data Analysis
USE layoffs_dataset;
-- Task 01 — General Overview
#Q1.How many records are included in the cleaned dataset?=>1996
SELECT COUNT(*) 
FROM layoff_staging2;
#Q2.How many companies are represented in the dataset?=>1628
SELECT COUNT(DISTINCT company) AS total_companies 
FROM layoff_staging2;
#Q3.What is the total number of employees laid off across recorded events?=>383959
SELECT SUM(total_laid_off) AS total_employees_laid_off
FROM layoff_staging2;
#Q4.What is the average number of layoffs per recorded event?=>237.3047
SELECT AVG(total_laid_off) AS avg_layoffs
FROM layoff_staging2;
#Q5.What is the median number of layoffs per recorded event?=>80.0000
WITH ordered_layoffs AS (
    SELECT 
        total_laid_off,
        ROW_NUMBER() OVER (ORDER BY total_laid_off ASC) AS rn, #Rank the observations
        COUNT(*) OVER () AS total_rows #Determine the number of observations
    FROM layoff_staging2
    WHERE total_laid_off IS NOT NULL #Exclude NULL values
)
SELECT AVG(total_laid_off) AS median_layoffs #Calculate the median
FROM ordered_layoffs
WHERE rn IN (FLOOR((total_rows + 1) / 2), CEIL((total_rows + 1) / 2)); #Identify the middle observation(s)
#Q6.What is the distribution of missing values across key analytical columns?
SELECT 
    COUNT(*) AS total_rows,
    COUNT(*) - COUNT(company) AS missing_company,
    COUNT(*) - COUNT(location) AS missing_location,
    COUNT(*) - COUNT(industry) AS missing_industry,
    COUNT(*) - COUNT(total_laid_off) AS missing_total_laid_off,
    COUNT(*) - COUNT(percentage_laid_off) AS missing_percentage_laid_off,
    COUNT(*) - COUNT(`date`) AS missing_date,
    COUNT(*) - COUNT(stage) AS missing_stage,
    COUNT(*) - COUNT(country) AS missing_country,
    COUNT(*) - COUNT(funds_raised_millions) AS missing_funds_raised
FROM layoff_staging2;

-- Task 02 — Time Trend Analysis
-- Task 02.1 — Yearly Analysis
#Q1.Which year recorded the highest total layoffs?
WITH yearly_layoffs AS (
    SELECT 
        YEAR(`date`) AS layoff_year,
        SUM(total_laid_off) AS total_laid_off
    FROM layoff_staging2
    WHERE `date` IS NOT NULL
    GROUP BY YEAR(`date`)
)
SELECT layoff_year,total_laid_off
FROM yearly_layoffs
ORDER BY total_laid_off DESC;
# The year 2022 recorded the highest total number of layoffs, with 160,961 employees laid off.
WITH yearly_layoffs AS (
    SELECT 
        YEAR(`date`) AS layoff_year,
        SUM(total_laid_off) AS total_laid_off
    FROM layoff_staging2
    WHERE `date` IS NOT NULL
    GROUP BY YEAR(`date`)
)
SELECT layoff_year,total_laid_off
FROM yearly_layoffs
ORDER BY total_laid_off DESC
LIMIT 1;
#Q2.How did total layoffs change year over year?
WITH yearly_layoffs AS (
    SELECT 
        YEAR(`date`) AS layoff_year,
        SUM(total_laid_off) AS total_laid_off
    FROM layoff_staging2
    WHERE `date` IS NOT NULL
    GROUP BY YEAR(`date`)
)
SELECT layoff_year,total_laid_off,
    LAG(total_laid_off) OVER (ORDER BY layoff_year) AS prev_year_layoffs,
    total_laid_off - LAG(total_laid_off) OVER (ORDER BY layoff_year) AS yoy_change,
    ROUND(
        (total_laid_off - LAG(total_laid_off) OVER (ORDER BY layoff_year)) * 100.0 
        / LAG(total_laid_off) OVER (ORDER BY layoff_year),2) AS yoy_pct_change
FROM yearly_layoffs
ORDER BY layoff_year ASC;

SELECT
    COUNT(*) AS records_without_date,
    SUM(total_laid_off) AS layoffs_without_date
FROM layoff_staging2
WHERE `date` IS NULL;
-- Task 02.2: Monthly Analysis
#Q3.Which month recorded the highest total layoffs?
WITH monthly_layoffs AS (
    SELECT 
        MONTH(`date`) AS layoff_month,
        SUM(total_laid_off) AS total_laid_off
    FROM layoff_staging2
    WHERE `date` IS NOT NULL
    GROUP BY MONTH(`date`)
)
SELECT layoff_month,total_laid_off
FROM monthly_layoffs
ORDER BY total_laid_off DESC;
# January is month that has the highest total layoffs 92037
WITH monthly_layoffs AS (
    SELECT 
        MONTH(`date`) AS layoff_month,
        SUM(total_laid_off) AS total_laid_off
    FROM layoff_staging2
    WHERE `date` IS NOT NULL
    GROUP BY MONTH(`date`)
)
SELECT layoff_month,total_laid_off
FROM monthly_layoffs
ORDER BY total_laid_off DESC
LIMIT 1;
#Q3+.Which specific month and year recorded the highest total layoffs?
WITH ym_layoffs AS (
    SELECT 
        YEAR(`date`) AS layoff_year,
        MONTH(`date`) AS layoff_month,
        SUM(total_laid_off) AS total_laid_off
    FROM layoff_staging2
    WHERE `date` IS NOT NULL
    GROUP BY  YEAR(`date`),MONTH(`date`)
)
SELECT layoff_year,layoff_month,total_laid_off
FROM ym_layoffs
ORDER BY total_laid_off DESC;
# January (2023) is month that has the highest total layoffs 84714
WITH ym_layoffs AS (
    SELECT 
        YEAR(`date`) AS layoff_year,
        MONTH(`date`) AS layoff_month,
        SUM(total_laid_off) AS total_laid_off
    FROM layoff_staging2
    WHERE `date` IS NOT NULL
    GROUP BY  YEAR(`date`),MONTH(`date`)
)
SELECT layoff_year,layoff_month,total_laid_off
FROM ym_layoffs
ORDER BY total_laid_off DESC
LIMIT 1;
# Q4. How did monthly layoffs evolve from 2020 to 2023?
WITH ym_layoffs AS (
    SELECT 
        YEAR(`date`) AS layoff_year,
        MONTH(`date`) AS layoff_month,
        SUM(total_laid_off) AS total_laid_off
    FROM layoff_staging2
    WHERE `date` IS NOT NULL
    GROUP BY  YEAR(`date`),MONTH(`date`)
)
SELECT layoff_year,layoff_month,total_laid_off,
    LAG(total_laid_off) OVER (ORDER BY layoff_year, layoff_month) AS prev_observed_month_layoffs,
    total_laid_off - LAG(total_laid_off) OVER (ORDER BY layoff_year, layoff_month) AS mom_change,
    ROUND(
        (total_laid_off - LAG(total_laid_off) OVER (ORDER BY layoff_year, layoff_month)) * 100.0 
        / NULLIF(LAG(total_laid_off) OVER (ORDER BY layoff_year, layoff_month), 0),2) AS mom_pct_change
FROM ym_layoffs
ORDER BY layoff_year, layoff_month ASC;
#Q5.Which months experienced the largest sudden increases in layoffs?
WITH sub_ym_layoffs AS(
    WITH ym_layoffs AS (
        SELECT 
            YEAR(`date`) AS layoff_year,
            MONTH(`date`) AS layoff_month,
            SUM(total_laid_off) AS total_laid_off
        FROM layoff_staging2
        WHERE `date` IS NOT NULL
        GROUP BY  YEAR(`date`),MONTH(`date`)
    )
    SELECT layoff_year,layoff_month,total_laid_off,
        LAG(total_laid_off) OVER (ORDER BY layoff_year, layoff_month) AS prev_observed_month_layoffs,
        total_laid_off - LAG(total_laid_off) OVER (ORDER BY layoff_year, layoff_month) AS mom_change 
    FROM ym_layoffs
)
SELECT layoff_year,layoff_month,total_laid_off,prev_observed_month_layoffs, mom_change 
FROM sub_ym_layoffs
WHERE mom_change > 0
ORDER BY mom_change DESC, layoff_year ASC, layoff_month ASC
LIMIT 5;
#Q6.Were peak periods driven by many companies or a few large events?
SELECT
    YEAR(`date`) AS layoff_year,
    MONTH(`date`) AS layoff_month,
    -- Calculate total layoffs
    SUM(total_laid_off) AS total_laid_off,
    -- Count distinct companies
    COUNT(DISTINCT company) AS number_of_companies,
    -- Count layoff records
    COUNT(*) AS number_of_records,
    -- Find the largest layoff event
    MAX(total_laid_off) AS largest_layoff_event,
    -- Calculate average layoffs per record
    AVG(total_laid_off) AS avg_layoffs_per_event
FROM layoff_staging2
-- Filter January 2023 and November 2022
WHERE
    (`date` >= '2023-01-01' AND `date` < '2023-02-01')
    OR
    (`date` >= '2022-11-01' AND `date` < '2022-12-01')
-- Group by year and month
GROUP BY YEAR(`date`), MONTH(`date`)
-- Sort the results
ORDER BY layoff_year, layoff_month;
#Q7. Which companies contributed the most to layoffs during peak periods?
WITH company_month_layoffs AS (
    -- Step 1: Calculate layoffs for each company in each month
    SELECT 
        YEAR(`date`) AS layoff_year,
        MONTH(`date`) AS layoff_month,
        company, 
        SUM(total_laid_off) AS total_laid_off
    FROM layoff_staging2
    WHERE
        (`date` >= '2023-01-01' AND `date` < '2023-02-01')
        OR
        (`date` >= '2022-11-01' AND `date` < '2022-12-01')
    GROUP BY YEAR(`date`), MONTH(`date`),company
    ORDER BY YEAR(`date`), MONTH(`date`),total_laid_off DESC),

ranked_companies AS (
    -- Step 2: Rank companies within each month
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY layoff_year, layoff_month
            ORDER BY total_laid_off DESC
        ) AS company_rank
    FROM company_month_layoffs
)
-- Step 3: Return the Top 5 companies in each month
SELECT *
FROM ranked_companies
WHERE company_rank <= 5
ORDER BY layoff_year, layoff_month, company_rank;
 
-- Task 03 — Industry Analysis
#Q1.Which industries recorded the highest total layoffs?
SELECT industry, 
    SUM(total_laid_off) AS total_laid_off,
    COUNT(DISTINCT company),
    COUNT(*)
FROM layoff_staging2
WHERE industry IS NOT NULL  
    AND total_laid_off IS NOT NULL
GROUP BY industry
ORDER BY total_laid_off DESC;
#Q2.Which industries had the highest number of companies affected?
SELECT industry, 
     COUNT(DISTINCT company) AS num_companies,
    SUM(total_laid_off) AS total_laid_off
FROM layoff_staging2
WHERE industry IS NOT NULL  
    AND total_laid_off IS NOT NULL
GROUP BY industry
ORDER BY num_companies DESC;
#Q3.Which industries had the highest average and median layoffs per event?=> Food and Travel has the same avg_layoffs and median_layoffs (80.000)
WITH ordered_layoffs AS (
    SELECT industry,
        total_laid_off,
        ROW_NUMBER() OVER (PARTITION BY industry ORDER BY total_laid_off ASC) AS rn, #Rank the observations
        COUNT(*) OVER (PARTITION BY industry) AS total_rows, #Determine the number of observations
          AVG(total_laid_off) OVER (PARTITION BY industry) AS avg_layoffs
    FROM layoff_staging2
    WHERE total_laid_off IS NOT NULL
        AND industry IS NOT NULL  #Exclude NULL values
)
SELECT industry,
    MAX(avg_layoffs) AS avg_layoffs,
    AVG(total_laid_off) AS median_layoffs #Calculate the median
FROM ordered_layoffs
WHERE rn IN (FLOOR((total_rows + 1) / 2), CEIL((total_rows + 1) / 2)) #Identify the middle observation(s)
GROUP BY industry
ORDER BY avg_layoffs DESC;
#Q4.How did layoffs evolve across industries over time?
WITH ym_layoffs AS (
    SELECT industry,
        YEAR(`date`) AS layoff_year,
        MONTH(`date`) AS layoff_month,
        SUM(total_laid_off) AS total_laid_off
    FROM layoff_staging2
    WHERE `date` IS NOT NULL
        AND industry IS NOT NULL  #Exclude NULL values
    GROUP BY industry, YEAR(`date`),MONTH(`date`)
)
SELECT industry,layoff_year,layoff_month,total_laid_off,
    LAG(total_laid_off) OVER (PARTITION BY industry ORDER BY layoff_year, layoff_month) AS prev_observed_month_layoffs,
    total_laid_off - LAG(total_laid_off) OVER (PARTITION BY industry ORDER BY layoff_year, layoff_month) AS mom_change,
    ROUND(
        (total_laid_off - LAG(total_laid_off) OVER (PARTITION BY industry ORDER BY layoff_year, layoff_month)) * 100.0 
        / NULLIF(LAG(total_laid_off) OVER (PARTITION BY industry ORDER BY layoff_year, layoff_month), 0),2) AS mom_pct_change
FROM ym_layoffs
ORDER BY industry, layoff_year, layoff_month;
#Q5.Which industries experienced the most significant increases in layoffs?
WITH sub_ym_layoffs AS(
    WITH ym_layoffs AS (
        SELECT industry,
            YEAR(`date`) AS layoff_year,
            MONTH(`date`) AS layoff_month,
            SUM(total_laid_off) AS total_laid_off
        FROM layoff_staging2
        WHERE `date` IS NOT NULL
            AND industry IS NOT NULL
        GROUP BY industry, YEAR(`date`),MONTH(`date`)
    )
    SELECT industry,layoff_year,layoff_month,total_laid_off,
        LAG(total_laid_off) OVER (PARTITION BY industry ORDER BY layoff_year, layoff_month) AS prev_observed_month_layoffs,
        total_laid_off - LAG(total_laid_off) OVER (PARTITION BY industry ORDER BY layoff_year, layoff_month) AS mom_change 
    FROM ym_layoffs
)
SELECT industry,MAX(mom_change) AS largest_increase
FROM sub_ym_layoffs
WHERE mom_change > 0
GROUP BY industry
ORDER BY largest_increase DESC;

-- Task 04 — Company Analysis
#Q1.Which companies recorded the highest total layoffs?
SELECT company, 
    SUM(total_laid_off) AS total_laid_off,
    COUNT(*) AS number_of_records
FROM layoff_staging2
WHERE  total_laid_off IS NOT NULL
    AND company IS NOT NULL
GROUP BY company
ORDER BY total_laid_off DESC;
#Q2.Which companies had the highest percentage of employees laid off?
WITH ranked_layoffs AS (
    SELECT
        company,percentage_laid_off,
        `date`,
        industry,
        ROW_NUMBER() OVER (
            PARTITION BY company
            ORDER BY percentage_laid_off  DESC
        ) AS rn
    FROM layoff_staging2
    WHERE percentage_laid_off IS NOT NULL
      AND company IS NOT NULL
)
SELECT
    company,
    percentage_laid_off,
    `date`,
    industry
FROM ranked_layoffs
WHERE rn = 1
ORDER BY percentage_laid_off DESC;
#Q3.Which companies experienced repeated layoffs?
SELECT company,
    COUNT(*) AS number_of_records,
    SUM(total_laid_off) AS total_laid_off
FROM layoff_staging2
WHERE  total_laid_off IS NOT NULL
    AND company IS NOT NULL
GROUP BY company
HAVING number_of_records >= 2
ORDER BY number_of_records DESC
LIMIT 30;
#Q4.How concentrated were layoffs among the top companies?
WITH company_layoffs AS (
    SELECT
        company,
        SUM(total_laid_off) AS total_laid_off
    FROM layoff_staging2
    WHERE total_laid_off IS NOT NULL
      AND company IS NOT NULL
    GROUP BY company
),
top5_company_layoff AS (
    SELECT *
    FROM company_layoffs
    ORDER BY total_laid_off DESC
    LIMIT 5
),
top10_company_layoff AS (
    SELECT *
    FROM company_layoffs
    ORDER BY total_laid_off DESC
    LIMIT 10
),
overall_layoff AS (
    SELECT SUM(total_laid_off) AS overall_layoffs
    FROM company_layoffs
),
top5_total_layoff AS (
    SELECT SUM(total_laid_off) AS top5_total_layoffs
    FROM top5_company_layoff
),
top10_total_layoff AS (
    SELECT SUM(total_laid_off) AS top10_total_layoffs
    FROM top10_company_layoff
)
SELECT
    overall_layoffs, 
    top5_total_layoffs,
    ROUND((top5_total_layoffs / overall_layoffs) * 100, 2) AS top5_share,
    top10_total_layoffs,
    ROUND((top10_total_layoffs / overall_layoffs) * 100, 2) AS top10_share
FROM overall_layoff,
     top5_total_layoff,
     top10_total_layoff;
#Q4=>overall_layoffs = 383959, top5_total_layoffs = 61240,top5_share = 15.95, top10_total_layoffs = 98576, top10_share = 25.67

-- Task 05 - Geographic Analysis
#Q1. Which countries recorded the highest total number of layoffs?
SELECT country,
    SUM(total_laid_off) AS total_laid_off,
    COUNT(*) AS num_of_records_of_country,
    COUNT(DISTINCT company) num_of_company_of_country
FROM layoff_staging2 
WHERE total_laid_off IS NOT NULL 
    AND country IS NOT NULL
GROUP BY country
ORDER BY total_laid_off DESC
LIMIT 10;
#Q2. Which countries have the highest average layoffs per recorded event?
SELECT country,
    AVG(total_laid_off) AS avg_total_laid_off,
    COUNT(*) AS num_of_records_of_country,
    COUNT(DISTINCT company) num_of_company_of_country
FROM layoff_staging2 
WHERE total_laid_off IS NOT NULL 
    AND country IS NOT NULL
GROUP BY country
ORDER BY avg_total_laid_off DESC
LIMIT 10;
#Q3. Which countries have the highest number of companies affected by layoffs?
SELECT country,
    COUNT(DISTINCT company) num_of_company_of_country,
    SUM(total_laid_off) AS total_laid_off,
    COUNT(*) AS num_of_records_of_country
FROM layoff_staging2 
WHERE total_laid_off IS NOT NULL 
    AND country IS NOT NULL
GROUP BY country
ORDER BY num_of_company_of_country DESC
LIMIT 10;
#Q4.How are layoffs distributed across countries over time?
SELECT country, 
    YEAR(`date`) AS layoff_year,
    MONTH(`date`) AS layoff_month,
    SUM(total_laid_off) AS total_laid_off
FROM layoff_staging2
WHERE country IS NOT NULL
    AND `date` IS NOT NULL
    AND total_laid_off IS NOT NULL
GROUP BY country,YEAR(`date`), MONTH(`date`)
ORDER BY country,YEAR(`date`), MONTH(`date`);
#Q5.Which countries experienced the most severe layoff events?
#Q5.1:Absolute severity: Which countries recorded the largest individual layoff events?
WITH country_layoff_rank AS(
    SELECT country, company,`date`,
        total_laid_off,
        RANK() OVER (PARTITION BY country ORDER BY total_laid_off DESC) AS rn
    FROM layoff_staging2
    WHERE country IS NOT NULL
        AND `date` IS NOT NULL
        AND total_laid_off IS NOT NULL
)
SELECT *
FROM country_layoff_rank
WHERE rn = 1;
#Q5.2:Relative Layoff Severity: Which companies recorded the highest percentage of employees laid off in each country?
WITH country_percentage_layoff_rank AS(
    SELECT country, company,`date`,
        percentage_laid_off,
        RANK() OVER (PARTITION BY country ORDER BY percentage_laid_off DESC) AS rn
    FROM layoff_staging2
    WHERE country IS NOT NULL
        AND `date` IS NOT NULL
        AND percentage_laid_off IS NOT NULL
)
SELECT *
FROM country_percentage_layoff_rank
WHERE rn = 1;
#Q6.Are layoffs concentrated in a small number of countries?
WITH country_layoffs AS (
    SELECT
        country,
        SUM(total_laid_off) AS total_laid_off
    FROM layoff_staging2
    WHERE total_laid_off IS NOT NULL
      AND country IS NOT NULL
    GROUP BY country
),
top5_country_layoff AS (
    SELECT *
    FROM country_layoffs
    ORDER BY total_laid_off DESC
    LIMIT 5
),
top10_country_layoff AS (
    SELECT *
    FROM country_layoffs
    ORDER BY total_laid_off DESC
    LIMIT 10
),
overall_layoff AS (
    SELECT SUM(total_laid_off) AS overall_layoffs
    FROM country_layoffs
),
top5_total_layoff AS (
    SELECT SUM(total_laid_off) AS top5_total_layoffs
    FROM top5_country_layoff
),
top10_total_layoff AS (
    SELECT SUM(total_laid_off) AS top10_total_layoffs
    FROM top10_country_layoff
)
SELECT
    overall_layoffs, 
    top5_total_layoffs,
    ROUND((top5_total_layoffs / overall_layoffs) * 100, 2) AS top5_share,
    top10_total_layoffs,
    ROUND((top10_total_layoffs / overall_layoffs) * 100, 2) AS top10_share
FROM overall_layoff,
     top5_total_layoff,
     top10_total_layoff;
#Q6=>overall_layoffs = 383959, top5_total_layoffs = 331727,top5_share = 86.40, top10_total_layoffs = 365045, top10_share = 95.07


-- Task 06 — Funding and Company Stage Analysis
-- Part A — Company Stage Analysis
#Q1. Which company stages recorded the highest total layoffs? 
SELECT stage,
    SUM(total_laid_off) AS total_laid_off
FROM layoff_staging2
WHERE total_laid_off IS NOT NULL
AND stage IS NOT NULL
GROUP BY stage
ORDER BY total_laid_off DESC;
#Q2. Which company stages had the highest average layoffs per recorded event?
SELECT stage,
    AVG(total_laid_off) AS avg_laid_off
FROM layoff_staging2
WHERE total_laid_off IS NOT NULL
AND stage IS NOT NULL
GROUP BY stage
ORDER BY avg_laid_off DESC;
#Q3. Which company stages had the highest proportion of 100% layoffs?
WITH proportions AS(
   SELECT stage,
       SUM(CASE WHEN percentage_laid_off = 1 THEN 1 ELSE 0 END) AS num_percentage_layoffs,
       COUNT(percentage_laid_off) AS num_records
    FROM layoff_staging2
    WHERE percentage_laid_off IS NOT NULL
       AND stage IS NOT NULL
GROUP BY stage
)
SELECT stage,
    (num_percentage_layoffs / num_records) * 100.00 AS proportion
FROM proportions
ORDER BY proportion DESC;
-- Part B — Funding Analysis
#Q4. Is there a relationship between funds raised and total layoffs?
SELECT COUNT(funds_raised_millions) AS num_funds_raised_notnull,
    SUM(CASE WHEN funds_raised_millions IS NULL THEN 1 ELSE 0 END) AS num_funds_raised_null,
    MIN(funds_raised_millions) AS min_funds_raised,
    MAX(funds_raised_millions) AS max_funds_raised,
    AVG(funds_raised_millions) AS avg_funds_raised,
        
    COUNT(total_laid_off) AS num_total_layoffs_notnull,
    SUM(CASE WHEN total_laid_off IS NULL THEN 1 ELSE 0 END) AS num_total_layoffs_null,
    MIN(total_laid_off) AS min_total_layoffs,
    MAX(total_laid_off) AS max_total_layoffs,
    AVG(total_laid_off) AS avg_total_layoffs,

    SUM(CASE WHEN funds_raised_millions IS NOT NULL AND total_laid_off IS NOT NULL THEN 1 ELSE 0 END) AS num_valid_pairs
FROM layoff_staging2;
#num_funds_raised_notnull=1831,num_funds_raised_null=165,min_funds_raised=0,max_funds_raised=121900,avg_funds_raised=874.7733
#num_total_layoffs_notnull=1618,num_total_layoffs_null=378,min_total_layoffs=3,max_total_layoffs=12000,avg_total_layoffs=237.3047
#num_valid_pairs = 1488

#Q5. Do highly funded companies also experience significant layoffs?
WITH funding_groups AS (
    SELECT
        company,
        funds_raised_millions,
        total_laid_off,

        NTILE(3) OVER (
            ORDER BY funds_raised_millions
        ) AS funding_group
    FROM layoff_staging2
    WHERE funds_raised_millions IS NOT NULL
),
ordered_layoffs AS (
    SELECT 
        funding_group,
        company,
        total_laid_off,
        ROW_NUMBER() OVER (PARTITION BY funding_group ORDER BY total_laid_off ASC) AS rn,
        COUNT(*) OVER (PARTITION BY funding_group) AS total_rows
    FROM funding_groups
    WHERE total_laid_off IS NOT NULL
),
median_by_group AS(
    SELECT funding_group,
        AVG(total_laid_off) AS median_layoffs #Calculate the median
    FROM ordered_layoffs
    WHERE rn IN (FLOOR((total_rows + 1) / 2), CEIL((total_rows + 1) / 2)) #Identify the middle 
    GROUP BY funding_group
)
SELECT
    CASE
        WHEN f.funding_group = 1 THEN 'Low'
        WHEN f.funding_group = 2 THEN 'Medium'
        WHEN f.funding_group = 3 THEN 'High'
    END AS funding_level,
    COUNT(*) AS total_records,
    COUNT(f.total_laid_off) AS records_with_layoffs,
    COUNT(DISTINCT f.company) AS distinct_companies,
    SUM(f.total_laid_off) AS total_laid_off,
    AVG(f.total_laid_off) AS avg_layoffs,
    m.median_layoffs
FROM funding_groups f
JOIN median_by_group m
    ON m.funding_group = f.funding_group
GROUP BY f.funding_group
ORDER BY f.funding_group;


