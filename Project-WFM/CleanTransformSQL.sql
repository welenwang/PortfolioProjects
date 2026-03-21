/*
Building an inbound volume forecasting + 
staffing model dashboard

SQL (clean + transform)
Python (forecast with pandas)
Looker (dashboard showing forecasted vs actual volume,
staffing requirements, SLA attainment)
*/

-- inspecting data
SELECT
	*
FROM
	CallCenterMetric;


SELECT
	COUNT(*) AS TotalRows,
	COUNT(DISTINCT CallId) AS UniqueCallIds,
	COUNT(CASE WHEN Answered = 'Y' THEN 1 END) As AnsweredCalls,
	COUNT(CASE WHEN Resolved = 'N' Then 1 END) as ResolvedCalls,
	AVG(SpeedAnswerSeconds) AS AvgSpeedAnswer,
	AVG(SatisfactionRating) AS AvgSatisfaction
FROM
	CallCenterMetric
/* Result: 5000 total rows
5000 unique CallIds
4054 answered calls
1354 resolved calls
67.52 average speed to answer (seconds)
3.4 average satisfaction rating (out of 5)
*/


-- I suspect that NULL values are due to calls that were not answered
SELECT
	*
FROM
	CallCenterMetric
WHERE
	SpeedAnswerSeconds IS NULL
	OR AvgTalkDurationSeconds IS NULL
	OR SatisfactionRating IS NULL;
-- Result: 946 rows of NULLs. All NULLs have N for Answered and Resolved
-- I'll keep them as NULLs so it doesn't affect calculations

-- Finding duplicates. I consider duplicates if all columns are the same, except for CallId
-- Creating CTE with ROW_NUMBER to identify dupes
WITH Duplicates AS(
	SELECT
		*,
		ROW_NUMBER() OVER(PARTITION BY 
		Agent,
		Date,
		Time,
		Topic,
		Answered,
		Resolved,
		SpeedAnswerSeconds,
		AvgTalkDurationSeconds,
		SatisfactionRating
		ORDER BY
		Agent) AS row_num
	FROM
		CallCenterMetric)

SELECT
	*
FROM
	Duplicates
WHERE
	row_num > 1;
-- Result: 0 duplicates


-- Time column incorrectly was in datetime format
-- I am checking how the table would look if I converted it to time
SELECT
	CAST(Time AS TIME(0)) AS TimeOnly
FROM
	CallCenterMetric;


ALTER TABLE CallCenterMetric
ALTER COLUMN Time TIME(0);


-- I noticed the same datetime issue for the AvgTalkDuration column
-- Used DATEPART to extract minutes & seconds to convert it to total seconds which is more useful for analysis
SELECT
	(DATEPART(MINUTE, AvgTalkDuration) *60) +
	(DATEPART(SECOND, AvgTalkDuration)) AS AvgTalkDurationSeconds,
	AvgTalkDuration
FROM
	CallCenterMetric;

-- Add new column first to avoid any mistakes in the UPDATE statement
ALTER TABLE CallCenterMetric
ADD AvgTalkDurationSeconds INT;

-- Update the new column with the converted values
UPDATE CallCenterMetric
SET AvgTalkDurationSeconds =
	(DATEPART(MINUTE, AvgTalkDuration) *60) +
	(DATEPART(SECOND, AvgTalkDuration));

-- Dropping AvgTalkDuration since it is no longer needed with my new column with the correct format
ALTER TABLE CallCenterMetric
DROP COLUMN AvgTalkDuration;


-- Breaking apart the Date and Time columns into separate Year, Month, Day, Hour, Minute columns for analysis
-- I will also add a weekday column to analyze call volume by day of the week and weekend vs weekday columns
SELECT
	*,
	YEAR(Date) AS Year,
	MONTH(Date) AS Month,
	DAY(Date) AS Day,
	DATEPART(HOUR, Time) AS Hour,
	DATEPART(MINUTE, Time) AS Minute,
	DATEPART(Weekday, Date) AS Weekday,
	DATENAME(Weekday, Date) AS WeekdayName,
	(CASE -- Breaking up the days into weekday or weekend
		WHEN DATEPART(Weekday, Date) IN (2,3,4,5,6) 
			THEN 'Weekday' 
		ELSE 'Weekend' 
	END) AS WeekdayWeekend,
	(CASE -- Breaking up the time slots and naming them morning, noon, afternoon, and evening 
		WHEN DATEPART(HOUR, Time) BETWEEN 8 AND 11 
			THEN 'Morning'
		WHEN DATEPART(HOUR, Time) = 12
			THEN 'Noon'
		WHEN DATEPART(HOUR, Time) BETWEEN 13 AND 16 
			THEN 'Afternoon'
		WHEN DATEPART(HOUR, Time) BETWEEN 17 AND 24 
			THEN 'Evening'
	END) AS TimeOfDay,
	CAST(Date AS DATETIME) + CAST(Time AS DATETIME) AS CallDateTime
FROM
	CallCenterMetric;


ALTER TABLE CallCenterMetric
ADD Year INT,
	Month INT,
	Day  INT,
	Weekday INT,
	WeekdayName VARCHAR(20),
	IsWeekend BIT,
	Hour INT,
	Minute  INT,
	TimeOfDay VARCHAR(20),
	CallDateTime DATETIME;
	

UPDATE CallCenterMetric
SET Year = YEAR(Date),
	Month = MONTH(Date),
	Day = DAY(Date),
	Weekday = DATEPART(Weekday, Date),
	WeekdayName = DATENAME(Weekday, Date),
	IsWeekend = (CASE WHEN DATEPART(Weekday, Date) IN (2,3,4,5,6) THEN 0 ELSE 1 END),
	Hour = DATEPART(HOUR, Time),
	Minute = DATEPART(MINUTE, Time),
	TimeOfDay = (CASE 
		WHEN DATEPART(HOUR, Time) BETWEEN 8 AND 11 
			THEN 'Morning'
		WHEN DATEPART(HOUR, Time) = 12
			THEN 'Noon'
		WHEN DATEPART(HOUR, Time) BETWEEN 13 AND 16 
			THEN 'Afternoon'
		WHEN DATEPART(HOUR, Time) BETWEEN 17 AND 24 
			THEN 'Evening'
	END),
	CallDateTime = CAST(Date AS DATETIME) + CAST(Time AS DATETIME);


-- Creating a new view with re-organized column orders
CREATE VIEW CallCenterMetricClean AS
SELECT
	-- Identifiers first
	CallId,
	Agent,
	Date,
	Time,
	CallDateTime,
	-- Time components grouped together
	Year,
	Month,
	Day,
	Weekday,
	WeekdayName,
	IsWeekend,
	Hour,
	Minute,
	-- Call metrics
	Topic,
	Answered,
	Resolved,
	SpeedAnswerSeconds,
	AvgTalkDurationSeconds,
	SatisfactionRating
FROM
	CallCenterMetric


