# World-Life-Expectancy-Project-

# US-Household-Income-Project-DC
📂 **[SQL Query](https://github.com/davmaane/US-Household-Income-Project-DC/blob/main/US%20Household%20Income%20Project%20DC.sql)**


## Table of Contents
- [Project Overview](#project-overview)
- [Dataset Information](#dataset-information)
- [Tools & SQL Techniques Used](#tools--sql-techniques-used)
- [Data Quality Assessment](#data-quality-assessment)
- [Data Cleaning Process](#data-cleaning-process)
- [Cleaned Dataset Summary](#cleaned-dataset-summary)

---

## Project Overview
Clean, reliable data is the foundation of accurate health and economic analysis. This project focuses on auditing, deduplicating, and imputing missing records in the **World Life Expectancy dataset** (2,900+ global records spanning **2007–2022**) using **MySQL**, transforming raw, incomplete country-year tables into an analysis-ready dataset.

---

## Dataset Information
* **Source:** World Bank Group Observatory Data
* **Coverage:** 193 countries from **2007 to 2022** (~2,938 raw rows, 16 columns)
* **Row and Columns Count:** 2941 X 18

---

## Tools & SQL Techniques Used
* **Database:** MySQL (MySQL Workbench)
* **SQL Techniques:** Window Functions (`ROW_NUMBER() OVER(PARTITION BY ...)`), Self-Joins (`INNER JOIN` on `Country` and `Year ± 1`), Subqueries, String Concatenation (`CONCAT()`), `GROUP BY` / `HAVING` audits, and `UPDATE` / `DELETE` statements.

---

## Data Quality Assessment
An initial audit of the raw table revealed three primary data quality issues that would distort downstream averages and trend calculations:
* **Duplicate Country-Year Records:** Multiple rows sharing the exact same `Country` and `Year` combination.
* **Blank `Status` Values:** Missing `Developed` / `Developing` classifications (`''`) for countries whose status was already recorded in other years.
* **Missing `Life expectancy` Values:** Blank longevity entries for specific country-year rows (Afghanistan 2018 and Albania 2018).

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
Rather than dropping rows with blank `Status` fields, I populated blank fields by joining the table to itself on `Country` to backfill missing rows in the status column using populated records from the same country in other rows:

```sql
-- Backfill 'Developing' status
UPDATE world_life_expectancy t1
JOIN world_life_expectancy t2
    ON t1.Country = t2.Country
SET t1.Status = 'Developing'
WHERE t1.Status = ''
  AND t2.Status <> ''
  AND t2.Status = 'Developing';
---7 rows affected with 1 blsnk left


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

### 3. Dealing With Missing Values on the `Life Expentancy` Column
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

---

## Cleaned Dataset Summary
Key milestones completed to prepare the dataset for Exploratory Data Analysis:
* Identified and removed **3 duplicate country-year records** using `ROW_NUMBER()` and `CONCAT()`.
* Populated all **8 missing `Status` entries** (`Developing` / `Developed`) using a self-join on `Country`.
* Calculated and filled **2 missing `Life expectancy` values** (Afghanistan & Albania, 2018) using the midpoint average of adjacent years (ROUND((t2.`Life expectancy` + t3.`Life expectancy`) / 2, 1)).
* **Final Verification:** Confirmed zero remaining duplicate country-year keys and zero blank strings in `Status` or `Life expectancy`, leaving **2,935 clean, analysis-ready records**.


