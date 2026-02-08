SELECT
	*
FROM
	PortfolioProject..CovidDeaths
WHERE
	continent IS NOT NULL
ORDER BY
	3,
	4;


SELECT
	*
FROM
	PortfolioProject..CovidVaccinations
WHERE
	continent IS NOT NULL
ORDER BY
	3,
	4;

SELECT
	location,
	date,
	CEILING((total_cases_per_million*population)/1000000) AS total_cases,
	new_cases,
	total_deaths,
	population
FROM
	PortfolioProject..CovidDeaths
WHERE
	continent IS NOT NULL
ORDER BY
	1,
	2;

-- Looking at total cases vs total deaths in US
SELECT
	location,
	date,
	CEILING((total_cases_per_million*population)/1000000) AS total_cases,
	total_deaths,
	CEILING((total_deaths_per_million/total_cases_per_million)*100) AS Death_Percentage
FROM
	PortfolioProject..CovidDeaths
WHERE
	location LIKE 'United States' AND
	continent IS NOT NULL
ORDER BY
	1,
	2;

-- Looking at total cases vs population
-- Shows what percentage of population got Covid
SELECT
	location,
	date,
	population,
	CEILING((total_cases_per_million*population)/1000000) AS total_cases,
	-- Translated total cases per million to total cases /population 
	(CEILING((total_cases_per_million*population)/1000000)/population)*100 AS PercentPopulationInfected
FROM
	PortfolioProject..CovidDeaths
WHERE
	location = 'United States' AND
	continent IS NOT NULL
ORDER BY
	1,
	2;


-- Looking at countries with highest infection rate compared to population
SELECT
	location,
	population,
	-- taking the highest covid infection count for the total covid case rate
	MAX(CEILING((total_cases_per_million*population)/1000000)) AS HighestInfectionCount,
	-- Translated total cases per million to total cases /population 
	MAX(CEILING((total_cases_per_million*population)/1000000)/population)*100 AS PercentPopulationInfected
FROM
	PortfolioProject..CovidDeaths
WHERE
	continent IS NOT NULL
GROUP BY
	location,
	population
ORDER BY
	PercentPopulationInfected DESC;


-- Shows countries with highest death count per population
SELECT
	location,
	MAX(CAST(total_deaths AS BIGINT)) AS TotalDeathCount
FROM
	PortfolioProject..CovidDeaths
WHERE
	continent IS NOT NULL
GROUP BY
	location
ORDER BY
	TotalDeathCount DESC;


-- Shows death count by continent
SELECT
	continent,
	MAX(CAST(total_deaths AS BIGINT)) AS TotalDeathCount
FROM
	PortfolioProject..CovidDeaths
WHERE
	continent IS NOT NULL
GROUP BY
	continent
ORDER BY
	TotalDeathCount DESC;


-- GLOBAL NUMBERS of total cases, total deaths & death percentage
SELECT
	SUM(new_cases) AS TotalCases,
	SUM(CAST(new_deaths AS INT)) AS TotalDeaths,
	SUM(CAST(new_deaths AS INT))/SUM(new_cases)*100 AS DeathPercentage
FROM
	PortfolioProject..CovidDeaths
WHERE
	continent IS NOT NULL
ORDER BY
	1,
	2


-- Looking at total population vs. vaccinations using CTE
WITH PopVsVac(
	continent,
	location,
	date,
	population,
	new_vaccinations,
	RollingPeopleVaccinated)
AS (
SELECT
	CovDea.continent,
	CovDea.location,
	CovDea.date,
	CovDea.population,
	CovVac.new_vaccinations,
	SUM(CAST(CovVac.new_vaccinations AS INT)) OVER(PARTITION BY CovDea.location ORDER BY CovDea.location,CovDea.date) AS RollingPeopleVaccinated
FROM
	PortfolioProject..CovidDeaths AS CovDea
	JOIN PortfolioProject..CovidVaccinations AS CovVac
	ON CovDea.location = CovVac.location
	AND CovDea.date = CovVac.date
WHERE
	CovDea.continent IS NOT NULL)

SELECT
	*,
	(RollingPeopleVaccinated/population)*100
FROM
	PopVsVac



-- Creating View to store data for later visualizations
CREATE VIEW PercentPopulationVaccinated AS
SELECT
	CovDea.continent,
	CovDea.location,
	CovDea.date,
	CovDea.population,
	CovVac.new_vaccinations,
	SUM(CAST(CovVac.new_vaccinations AS INT)) OVER(PARTITION BY CovDea.location ORDER BY CovDea.location,CovDea.date) AS RollingPeopleVaccinated
FROM
	PortfolioProject..CovidDeaths AS CovDea
	JOIN PortfolioProject..CovidVaccinations AS CovVac
	ON CovDea.location = CovVac.location
	AND CovDea.date = CovVac.date
WHERE
	CovDea.continent IS NOT NULL

SELECT
	*
FROM
	PercentPopulationVaccinated