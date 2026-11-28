
-- World Life Expectancy (Data Cleaning & Exploratory Data Analysis)

USE world_life_expentancy;

SELECT *
FROM world_life_expectancy
;

-- checking for duplicates

SELECT Country, Year, CONCAT(Country,Year), COUNT(CONCAT(Country,Year))
FROM world_life_expectancy
GROUP BY Country, Year, CONCAT(Country,Year)
HAVING COUNT(CONCAT(Country,Year)) > 1;
-- 3 duplicate records found

SELECT Row_id,
concat(Country, Year),
ROW_NUMBER() OVER(PARTITION BY concat(Country, Year) ORDER BY concat(Country, Year)) row_num
FROM world_life_expectancy
;

SELECT *
FROM (
	SELECT Row_id,
	concat(Country, Year),
	ROW_NUMBER() OVER(PARTITION BY concat(Country, Year) ORDER BY concat(Country, Year)) Row_num
	FROM world_life_expectancy
    ) as Row_table
WHERE Row_num > 1 
;

 -- Removing duplicates
 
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

-- checking
SELECT Country, Year, CONCAT(Country,Year), COUNT(CONCAT(Country,Year))
FROM world_life_expectancy
GROUP BY Country, Year, CONCAT(Country,Year)
HAVING COUNT(CONCAT(Country,Year)) > 1;
-- 0 rows returned
 

--  Dealing With Missing Values on the `Status` Column

SELECT Status
FROM world_life_expectancy
WHERE Status = '';
-- 8 blank rows found on the 'status' column

SELECT DISTINCT Status
FROM world_life_expectancy
WHERE Status <> ''
;


SELECT DISTINCT Country
FROM world_life_expectancy
WHERE Status = 'Developing'
;

-- updating blank status' column

/*
UPDATE world_life_expectancy
SET Status = 'Developing'
WHERE Status = ''
  AND Country IN (SELECT DISTINCT Country
                    FROM world_life_expectancy
                    WHERE Status = 'Developing');
*/
-- Attempt 1 failed with MySQL Error 1093: cannot specify target table for update in FROM clause.


-- Trying another way using a self join
-- populating blanks with 'developing' if they have other rows with 'developing' in their 'status' column 

UPDATE world_life_expectancy t1
JOIN world_life_expectancy t2
	ON t1.Country = t2.Country
SET t1.Status = 'Developing'
WHERE t1.Status = ''
AND t2.Status <> ''
AND t2.Status = 'Developing';
-- 7 rows affected with 1 blank left

-- checking
SELECT Status
FROM world_life_expectancy
WHERE Status = '';
-- 1 row returned

-- populating blanks with 'developed' if they have other rows with 'developed' in their 'status' column 

UPDATE world_life_expectancy t1
JOIN world_life_expectancy t2
	ON t1.Country = t2.Country
SET t1.Status = 'Developed'
WHERE t1.Status = ''
AND t2.Status <> ''
AND t2.Status = 'Developed';

-- checking
SELECT Status
FROM world_life_expectancy
WHERE Status = '';
-- 0 row returned

--  Dealing With Missing Values on the `Life Expectancy` Column using a 3-way join

SELECT *
FROM world_life_expectancy
WHERE `Life expectancy` = '';
-- 2 blank rows found

SELECT t1.Country, t1.Year, t1.`Life expectancy`,
t2.Country, t2.Year, t2.`Life expectancy`,
t3.Country, t3.Year, t3.`Life expectancy`
FROM world_life_expectancy t1
JOIN world_life_expectancy t2
    ON  t1.Country = t2.Country 
    AND t1.Year = t2.Year - 1
JOIN world_life_expectancy t3
    ON  t1.Country = t3.Country 
    AND t1.Year = t3.Year + 1
WHERE t1.`Life expectancy` = ''
;

SELECT t1.Country, t1.Year, t1.`Life expectancy`,
t2.Country, t2.Year, t2.`Life expectancy`,
t3.Country, t3.Year, t3.`Life expectancy`,
round((t2.`Life expectancy` + t3.`Life expectancy`)/ 2,1)
FROM world_life_expectancy t1
JOIN world_life_expectancy t2
    ON  t1.Country = t2.Country 
    AND t1.Year = t2.Year - 1
JOIN world_life_expectancy t3
    ON  t1.Country = t3.Country 
    AND t1.Year = t3.Year + 1
WHERE t1.`Life expectancy` = ''
;


UPDATE world_life_expectancy t1
JOIN world_life_expectancy t2
    ON  t1.Country = t2.Country 
    AND t1.Year = t2.Year - 1
JOIN world_life_expectancy t3
    ON  t1.Country = t3.Country 
    AND t1.Year = t3.Year + 1
SET t1.`Life expectancy` = round((t2.`Life expectancy` + t3.`Life expectancy`)/ 2,1)
WHERE  t1.`Life expectancy` = '';
-- 2 blank fields have been populated with 59.2 and 76.6;

-- checking
SELECT *
FROM world_life_expectancy
WHERE `Life expectancy` = '';
-- 0 blank rows found

-- EXPLORATORY DATA ANALYSIS (EDA)

SELECT *
FROM world_life_expectancy;

--  Which countries achieved the biggest gains in life expectancy in the 15 years (2007 and 2022) period?

SELECT Country,
 MIN(`Life expectancy`), 
 MAX(`Life expectancy`),
round(MAX(`Life expectancy`) - MIN(`Life expectancy`),1) as Life_increase_15_years
FROM world_life_expectancy
GROUP BY Country
ORDER BY Country DESC ;
-- found some 0 outputs


-- Checking how many countries have 0 life expectancy (unrecorded)

SELECT COUNT(`Life expectancy`)
FROM world_life_expectancy
WHERE `Life expectancy` = 0 
ORDER BY Country DESC ;
-- 10 unrecorded rows and they are all for developing countries 

-- Filtering out 0's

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


-- Average Life expectancy per Year

SELECT Year, round(AVG(`Life expectancy`), 2) as Average_life_exp
FROM world_life_expectancy
WHERE `Life expectancy` <> 0 
GROUP BY Year
ORDER BY Year;
-- life expectancy has increased gradually from 66.75 in 2007 to 71.62 in 2022

SELECT * 
FROM world_life_expectancy;

-- Looking for correlation between the GDP and Life expectancy 

SELECT country, round( AVG(`Life expectancy`), 1) as Life_xp, round(AVG(GDP),1) as GDP
FROM world_life_expectancy
GROUP BY Country
HAVING Life_xp
AND GDP > 0
ORDER BY GDP DESC ;
-- at first glance at this countries with high GDP tends to have a significantly high Life_exp

-- Categorizing using CASE statements

SELECT 
SUM(CASE WHEN GDP >= 1500 THEN 1 ELSE 0 END) High_GDP_Count,
round(AVG(CASE WHEN GDP >= 1500 THEN `Life expectancy` ELSE null END),1) High_GDP_Life_expectancy,
SUM(CASE WHEN GDP < 1500 THEN 1 ELSE 0 END) Low_GDP_Count,
round(AVG(CASE WHEN GDP < 1500 THEN `Life expectancy` ELSE null END),1) Low_GDP_Life_expectancy
FROM world_life_expectancy
WHERE GDP > 0 AND `Life expectancy` > 0;
-- Top half countries with high gdp average a total of 74.4, while the bottom half average a total of 63.7 Years


-- What is the average life expectancy gap between `Developed` and `Developing` Countries?

SELECT Status, round(avg(`Life expectancy`),1)
FROM world_life_expectancy
WHERE `Life expectancy` > 0
GROUP BY Status;
-- Average life expectancy for developed is 79.2 and 67.1 for developing 


-- running  a count  
SELECT Status,
	COUNT(DISTINCT Country) AS Count, 
	round(avg(`Life expectancy`),1) AS avg_life_exp
FROM world_life_expectancy
WHERE `Life expectancy` > 0
GROUP BY Status;
-- There are 32 developed and 151 developing countries which favors the average of the developed 



-- Looking for correlation between the BMI and Life  expectancy 

SELECT country, round( AVG(`Life expectancy`), 1) as Life_xp, round(AVG(BMI),1) as BMI
FROM world_life_expectancy
GROUP BY Country
HAVING Life_xp > 0
AND BMI > 0
ORDER BY BMI DESC ;
-- there is no real correlation here 


-- Looking for correlation between the Adult Mortality and Life  expectancy 

SELECT Country,
 Year,
 `Life expectancy`, 
 `Adult Mortality`,
 SUM(`Adult Mortality`) OVER(PARTITION BY Country ORDER BY  Year) as Rolling_Total
FROM world_life_expectancy;


-- looking at the United States only 
SELECT Country,
 Year,
 `Life expectancy`, 
 `Adult Mortality`,
 SUM(`Adult Mortality`) OVER(PARTITION BY Country ORDER BY  Year) as Rolling_Total
FROM world_life_expectancy
WHERE Country LIKE '%united st%';
--  Inverse relationship observed, lower annual adult mortality aligns with steady gains in US life expectancy.