# World-Life-Expectancy-Project-DC-EDA

📂 **[SQL Query](https://github.com/davmaane/World-Life-Expectancy-Project-DC-EDA/blob/main/World%20Life%20Expectancy%20Project%20DC%20%26%20EDA.sql)**


## Table of Contents
- [Project Overview](#project-overview)
- [Dataset Information](#dataset-information)
- [Key Questions Answered](#key-questions-answered)
- [Tools & SQL Techniques Used](#tools--sql-techniques-used)
- [Data Quality Assessment](#data-quality-assessment)
- [Data Cleaning Process](#data-cleaning-process)
- [Cleaned Dataset Summary](#cleaned-dataset-summary)
- [Exploratory Data Analysis (EDA), Queries & Insights](#exploratory-data-analysis-eda-queries--insights)
- [Recommendations](#recommendations)
- [Limitations](#limitations)
---

## Project Overview
This is an end to end data cleaning to exploratory project. Clean, reliable data is the foundation of accurate health and economic analysis. This project focuses on reviewing, deduplicating, and populating missing records in the **World Life Expectancy dataset** (2,900+ global records spanning **2007–2022**) using **MySQL**, transforming raw, incomplete data and then following up with an exploratory data analysis.


---

## Dataset Information
* **Source:** World Bank Group Observatory Data
* **Coverage:** 193 countries from **2007 to 2022**
* **Row and Columns Count:** 2941 X 18


## Key Questions Answered
1. Which countries achieved the biggest gains in life expectancy between 2007 and 2022?
2. How strongly does national GDP correlate with higher average life expectancy?
3. What is the average life expectancy gap between `Developed` and `Developing` countries?
4. How do cumulative adult mortality rates trend over time for individual countries?


---

## Tools & SQL Techniques Used
* **Database:** MySQL (MySQL Workbench)
* **Data Cleaning Techniques:** Window Functions (`ROW_NUMBER() OVER(PARTITION BY ...)`), Self-Joins (`INNER JOIN` on `Country`), Subqueries, String Concatenation (`CONCAT()`), `GROUP BY` / `HAVING`, and `UPDATE` / `DELETE` statements.
* **EDA Techniques:** Conditional Aggregation (`CASE WHEN`), Rolling Window Sums (`SUM() OVER()`), `MIN()` / `MAX()` range calculations, `COUNT(DISTINCT)`, `GROUP BY`, and `HAVING` clauses.



---

## Data Quality Assessment
After reviewing the raw data, the key data quality issues that would distort averages and trend calculations were:
* Multiple rows sharing the exact same `Country` and `Year` combination.
* Missing 'Status' classifications for countries whose status was already recorded in other years.
* Blank 'life expectancy' column entries for specific country-year rows (Afghanistan 2018 and Albania 2018).

---

## Data Cleaning Process
*(Note: For reproducibility, the original raw `.csv` file is preserved untouched in this repository. In a production environment, the following `UPDATE` and `DELETE` transformations would be executed on a dedicated staging table.)*

### 1. Identifying & Removing Duplicate Records
By concatenating `Country` and `Year`, I identified duplicate country-year entries and used `ROW_NUMBER()` inside a subquery to isolate and delete the extra rows while keeping the original record intact:

```sql
DELETE FROM world_life_expectancy
WHERE Row_ID IN (
    SELECT Row_ID
    FROM (
        SELECT 
            Row_ID,
            CONCAT(Country, Year),
            ROW_NUMBER() OVER (
                PARTITION BY CONCAT(Country, Year) 
                ORDER BY CONCAT(Country, Year)
            ) AS row_num
        FROM world_life_expectancy
    ) AS row_table
    WHERE row_num > 1
);
```

**Before:**

<img width="305" height="132" alt="image" src="https://github.com/user-attachments/assets/7d4c0b59-311f-471f-9595-781ae2dc45c0" />

**After:**

<img width="307" height="107" alt="image" src="https://github.com/user-attachments/assets/372ffc4a-1aa0-4672-9008-ce0ac494f3f6" />

---

### 2. Dealing With Missing Values on the `Status` Column
I populated blank fields by joining the table to itself on `Country` to backfill missing rows in the status column using populated records from the same country in other rows:

```sql
-- Backfill 'Developing' status
UPDATE world_life_expectancy t1
JOIN world_life_expectancy t2
    ON t1.Country = t2.Country
SET t1.Status = 'Developing'
WHERE t1.Status = ''
  AND t2.Status <> ''
  AND t2.Status = 'Developing';
---7 rows affected with 1 blank left


-- Backfill 'Developed' status
UPDATE world_life_expectancy t1
JOIN world_life_expectancy t2
    ON t1.Country = t2.Country
SET t1.Status = 'Developed'
WHERE t1.Status = ''
  AND t2.Status <> ''
  AND t2.Status = 'Developed';
```

**Before:**

<img width="98" height="103" alt="image" src="https://github.com/user-attachments/assets/61254e1b-9985-4518-ad85-989bbd46efa1" />

**After:**

<img width="97" height="90" alt="image" src="https://github.com/user-attachments/assets/abe84200-c043-431b-a1e1-a50fbe33bc63" />


---

### 3. Dealing With Missing Values on the `Life Expectancy` Column
Two records (**Afghanistan 2018** and **Albania 2018**) had blank `Life expectancy` fields. Because national life expectancy changes gradually year-over-year, I imputed the missing figures by averaging each country's preceding year (`Year - 1`) and following year (`Year + 1`):

```sql
UPDATE world_life_expectancy t1
JOIN world_life_expectancy t2
    ON  t1.Country = t2.Country 
    AND t1.Year = t2.Year - 1
JOIN world_life_expectancy t3
    ON  t1.Country = t3.Country 
    AND t1.Year = t3.Year + 1
SET t1.`Life expectancy` = round((t2.`Life expectancy` + t3.`Life expectancy`)/ 2,1)
WHERE  t1.`Life expectancy` = '';
-- 2 blank fields have been populated with 59.2 and 76.6
```

**Before:**

<img width="268" height="91" alt="image" src="https://github.com/user-attachments/assets/419bce5b-8389-4353-a112-795372a863e8" />


**After:**

<img width="240" height="87" alt="image" src="https://github.com/user-attachments/assets/d1519ce9-8bf9-463e-aafe-bf2ee57dc34a" />


- no more blank fields
---

## Cleaned Dataset Summary
Key steps completed to prepare the dataset for Exploratory Data Analysis:
* Identified and removed **3 duplicate country-year records**.
* Populated all **8 missing `Status` entries** on the 'Status' column using a self-join .
* Calculated and filled **2 missing values** from the `Life expectancy` column.
* **Final Verification:** Confirmed zero remaining duplicate country-year keys and zero blank strings in `Status` or `Life expectancy`, leaving the dataset clean, and ready for analysis.


## Exploratory Data Analysis (EDA), Queries & Insights

### Insight 1: Countries with the Biggest 15-Year Gains in Life Expectancy (2007–2022)

``` sql
SELECT Country,
 MIN(`Life expectancy`) AS min_life_exp, 
 MAX(`Life expectancy`) AS max_life_exp,
 round(MAX(`Life expectancy`) - MIN(`Life expectancy`),1) AS Life_increase_15_years
FROM world_life_expectancy
GROUP BY Country
HAVING  MIN(`Life expectancy`) <> 0
AND MAX(`Life expectancy`) <> 0
ORDER BY Life_increase_15_years DESC ;
-- Haiti and Zimbabwe have achieved the biggest gains in life expectancy
```

Result:


<img width="547" height="207" alt="image" src="https://github.com/user-attachments/assets/d7b859e4-52c0-4cfa-ae29-cda4a828fe6d" />

- Haiti, Zimbabwe, Eritrea, Uganda, and Botswana have achieved the biggest gains in life expectancy over the 15 year period of 2007-2022

### Insight 2: GDP vs. Life Expectancy (High-GDP vs. Low-GDP Countries)
```sql
SELECT 
SUM(CASE WHEN GDP >= 1500 THEN 1 ELSE 0 END) High_GDP_Count,
round(AVG(CASE WHEN GDP >= 1500 THEN `Life expectancy` ELSE null END),1) High_GDP_Life_expectancy,
SUM(CASE WHEN GDP < 1500 THEN 1 ELSE 0 END) Low_GDP_Count,
round(AVG(CASE WHEN GDP < 1500 THEN `Life expectancy` ELSE null END),1) Low_GDP_Life_expectancy
FROM world_life_expectancy
WHERE GDP > 0 AND `Life expectancy` > 0;
```

Result:

<img width="623" height="58" alt="image" src="https://github.com/user-attachments/assets/766a79a6-4e8d-41cc-a367-4bf42debaab9" />

- There is a strong positive correlation between national GDP and life expectancy: countries with a GDP of $1,500 or higher average 74.4 years, compared to 63.7 years for countries below $1,500—a 10.7-year longevity gap.

### Insight 3: Developed vs. Developing Nations Comparison
Query:
```sql
SELECT Status,
	COUNT(DISTINCT Country) AS Count, 
	round(avg(`Life expectancy`),1) AS avg_life_exp
FROM world_life_expectancy
WHERE `Life expectancy` > 0
GROUP BY Status;
```

Result:


<img width="245" height="71" alt="image" src="https://github.com/user-attachments/assets/6bbd9c89-451c-4c05-ae0b-881ab4bb1c18" />

- Developed countries average 79.2 years compared to 67.1 years in developing countries (a 12.1-year gap). However, because there are only 32 developed countries versus 151 developing countries in the dataset, the smaller sample size favors the average of the developed


### Insight 4: Correlation Between Adult Mortality & Life Expectancy (United States)
Using a rolling total
```sql
SELECT Country,
 Year,
 `Life expectancy`, 
 `Adult Mortality`,
 SUM(`Adult Mortality`) OVER(PARTITION BY Country ORDER BY  Year) as Rolling_Total
FROM world_life_expectancy
WHERE Country LIKE '%united st%';
```
Result:
                                                                                                                                                                    

<img width="545" height="200" alt="image" src="https://github.com/user-attachments/assets/9f4b6447-5dd7-45a2-991d-897df1985b7e" />

- There is a clear **negative (inverse) correlation** between adult mortality and life expectancy. In the United States, years with lower adult mortality align with steady gains in life expectancy, while spikes in adult mortality during later years correspond directly with dips in overall life expectancy—confirming how sensitive national longevity is to adult mortality rates.

---

## Recommendations
1. Because countries below the $1,500 GDP lag nearly 10 years behind high-GDP economies, international health investments should prioritize primary care and disease prevention in low-GDP developing nations.
2. Policy teams should study the turnaround strategies used by top-gaining countries **Haiti and Zimbabwe** to adapt effective vaccination and sanitation programs for slower-improving nations.


## Limitations
* Several developing countries contained `0` values for `GDP` and `Life expectancy` across certain years and had to be excluded (`WHERE GDP > 0` and `WHERE `Life expectancy` > 0`) during statistical calculations so unreported figures did not pull averages down.



---


