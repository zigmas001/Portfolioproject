SELECT TOP (1000) [country]
      ,[continent]
      ,[date]
      ,[population]
      ,[total_cases]
      ,[new_cases]
      ,[total_deaths]
      ,[new_deaths]
      ,[new_cases_smoothed]
      ,[total_cases_per_million]
      ,[new_cases_per_million]
      ,[new_cases_smoothed_per_million]
  FROM [PortfolioProject01].[dbo].[CovidDeaths]
    -- World map: total COVID deaths by country
SELECT 
    country,
    MAX(CAST(total_deaths AS int)) AS TotalDeathCount
FROM PortfolioProject01..CovidDeaths
WHERE continent IS NOT NULL
GROUP BY country
ORDER BY TotalDeathCount DESC

-- Death percentage over time (global)
SELECT 
    date,
    SUM(new_cases) AS TotalCases,
    SUM(CAST(new_deaths AS int)) AS TotalDeaths,
    CASE 
        WHEN SUM(new_cases) = 0 THEN 0
        ELSE (SUM(CAST(new_deaths AS int)) / SUM(new_cases)) * 100 
    END AS DeathPercentage
FROM PortfolioProject01..CovidDeaths
WHERE continent IS NOT NULL
GROUP BY date
ORDER BY date ASC

-- Top 10 countries by total COVID death count
SELECT TOP 10
    country,
    MAX(CAST(total_deaths AS int)) AS TotalDeathCount
FROM PortfolioProject01..CovidDeaths
WHERE continent IS NOT NULL
GROUP BY country
ORDER BY TotalDeathCount DESC

-- Top 10 countries in Africa by total deaths
SELECT TOP 10
    country,
    MAX(CAST(total_deaths AS int)) AS TotalDeathCount
FROM PortfolioProject01..CovidDeaths
WHERE continent IS NOT NULL
    AND continent = 'Africa'
GROUP BY country
ORDER BY TotalDeathCount DESC

-- Total death count by continent
SELECT 
    continent,
    MAX(CAST(total_deaths AS int)) AS TotalDeathCount
FROM PortfolioProject01..CovidDeaths
WHERE continent IS NOT NULL
GROUP BY continent
ORDER BY TotalDeathCount DESC

-- Continental totals using the built-in aggregate rows
SELECT 
    country AS Continent,
    MAX(CAST(total_deaths AS int)) AS TotalDeathCount
FROM PortfolioProject01..CovidDeaths
WHERE continent IS NULL
    AND country NOT IN (
        'World', 
        'High income', 
        'Upper middle income',
        'Lower middle income', 
        'Low income',
        'International'
    )
GROUP BY country
ORDER BY TotalDeathCount DESC

-- Infection rate as % of population by country
SELECT
    country,
    population,
    MAX(CAST(total_cases AS int)) AS HighestInfectionCount,
    MAX((CAST(total_cases AS float) / NULLIF(population, 0))) * 100 AS PercentPopulationInfected
FROM PortfolioProject01..CovidDeaths
WHERE continent IS NOT NULL
GROUP BY country, population
ORDER BY PercentPopulationInfected DESC

-- Infection rate by country over time (for Tableau animation)
SELECT
    country,
    population,
    date,
    MAX(CAST(total_cases AS int)) AS HighestInfectionCount,
    MAX((CAST(total_cases AS float) / NULLIF(population, 0))) * 100 AS PercentPopulationInfected
FROM PortfolioProject01..CovidDeaths
WHERE continent IS NOT NULL
GROUP BY country, population, date
ORDER BY PercentPopulationInfected DESC

-- Smoothed daily new cases trend (global)
SELECT
    date,
    SUM(CAST(new_cases_smoothed AS float)) AS SmoothedCasesGlobal
FROM PortfolioProject01..CovidDeaths
WHERE continent IS NOT NULL
    AND new_cases_smoothed IS NOT NULL
GROUP BY date
ORDER BY date ASC

-- Raw vs smoothed comparison (useful for checking your data)
SELECT
    date,
    SUM(CAST(new_cases AS float)) AS RawDailyCases,
    SUM(CAST(new_cases_smoothed AS float)) AS SmoothedDailyCases
FROM PortfolioProject01..CovidDeaths
WHERE continent IS NOT NULL
    AND new_cases_smoothed IS NOT NULL
GROUP BY date
ORDER BY date ASC

-- Smoothed daily new cases by country (for Tableau country filter)
SELECT
    country,
    date,
    CAST(new_cases_smoothed AS float) AS SmoothedCases,
    CAST(new_cases_smoothed_per_million AS float) AS SmoothedCasesPerMillion
FROM PortfolioProject01..CovidDeaths
WHERE continent IS NOT NULL
    AND new_cases_smoothed IS NOT NULL
ORDER BY country, date ASC

--JOIN THE TWO CASE TABLES

SELECT*
FROM PortfolioProject01..CovidDeaths dea
JOIN PortfolioProject01..CovidVaccinations vac
ON dea.country = vac.country
and dea.date = vac.date
--NB: The above is so not to type the entire table everytime

-- Rolling vaccination progress by country using CTE
;WITH RollingVaccinations AS
(
SELECT
    dea.continent,
    dea.country,
    dea.date,
    dea.population,
    vac.new_vaccinations,
    SUM(CAST(vac.new_vaccinations AS float)) 
        OVER (
            PARTITION BY CAST(dea.country AS NVARCHAR(100))
            ORDER BY CAST(dea.country AS NVARCHAR(100)), CAST(dea.date AS DATE)
        ) AS RollingPeopleVaccinated
FROM PortfolioProject01..CovidDeaths dea
JOIN PortfolioProject01..CovidVaccinations vac
    ON dea.country = vac.country
    AND dea.date = vac.date
WHERE dea.continent IS NOT NULL
)
SELECT
    continent,
    country,
    date,
    population,
    new_vaccinations,
    RollingPeopleVaccinated,
    (RollingPeopleVaccinated / NULLIF(population, 0)) * 100 AS RollingVaccinationPercentage
FROM RollingVaccinations
ORDER BY country, date ASC

-- % of population vaccinated by country
;WITH VaccinationCoverage AS
(
SELECT
    dea.continent,
    dea.country,
    dea.date,
    dea.population,
    vac.people_vaccinated,
    vac.total_vaccinations,
    vac.new_vaccinations
FROM PortfolioProject01..CovidDeaths dea
JOIN PortfolioProject01..CovidVaccinations vac
    ON dea.country = vac.country
    AND dea.date = vac.date
WHERE dea.continent IS NOT NULL
    AND vac.people_vaccinated IS NOT NULL
)
SELECT
    country,
    population,
    MAX(CAST(people_vaccinated AS float)) AS PeopleVaccinated,
    MAX(CAST(total_vaccinations AS float)) AS TotalDosesAdministered,
    MAX((CAST(people_vaccinated AS float) / NULLIF(population, 0))) * 100 
        AS PercentPopulationVaccinated
FROM VaccinationCoverage
GROUP BY country, population
ORDER BY PercentPopulationVaccinated DESC

-- Vaccination rollout speed by continent over time
;WITH ContinentVaccinations AS
(
SELECT
    dea.continent,
    dea.date,
    dea.population,
    vac.new_vaccinations,
    vac.people_vaccinated
FROM PortfolioProject01..CovidDeaths dea
JOIN PortfolioProject01..CovidVaccinations vac
    ON dea.country = vac.country
    AND dea.date = vac.date
WHERE dea.continent IS NOT NULL
    AND vac.new_vaccinations IS NOT NULL
)
SELECT
    continent,
    date,
    SUM(CAST(new_vaccinations AS float)) AS DailyVaccinations,
    SUM(SUM(CAST(new_vaccinations AS float))) 
        OVER (
            PARTITION BY CAST(continent AS NVARCHAR(100))
            ORDER BY CAST(date AS DATE)
        ) AS RollingContinentVaccinations,
    SUM(CAST(population AS float)) AS ContinentPopulation,
    (SUM(SUM(CAST(new_vaccinations AS float))) 
        OVER (
            PARTITION BY CAST(continent AS NVARCHAR(100))
            ORDER BY CAST(date AS DATE)
        ) / NULLIF(SUM(CAST(population AS float)), 0)) * 100 
        AS RollingVaccinationRatePercent
FROM ContinentVaccinations
GROUP BY continent, date
ORDER BY continent, date ASC



-- Daily vaccination speed by continent (non-cumulative)
SELECT
    dea.continent,
    dea.date,
    SUM(CAST(vac.new_vaccinations AS float)) AS DailyVaccinations,
    SUM(CAST(dea.population AS float)) AS ContinentPopulation,
    (SUM(CAST(vac.new_vaccinations AS float)) / 
        NULLIF(SUM(CAST(dea.population AS float)), 0)) * 100 
        AS DailyVaccinationRatePercent
FROM PortfolioProject01..CovidDeaths dea
JOIN PortfolioProject01..CovidVaccinations vac
    ON dea.country = vac.country
    AND dea.date = vac.date
WHERE dea.continent IS NOT NULL
    AND vac.new_vaccinations IS NOT NULL
GROUP BY dea.continent, dea.date
ORDER BY dea.continent, dea.date ASC


-- Smoothed deaths vs vaccinations (cleaner for dashboard presentation)
SELECT
    dea.date,
    SUM(CAST(dea.new_cases_smoothed AS float))    AS SmoothedCases,
    SUM(CAST(dea.new_deaths AS float))            AS DailyDeaths,
    AVG(CAST(dea.new_deaths AS float))            AS AvgDailyDeaths,
    SUM(CAST(vac.new_vaccinations AS float))      AS DailyVaccinations,
    AVG(CAST(vac.new_vaccinations AS float))      AS AvgDailyVaccinations
FROM PortfolioProject01..CovidDeaths dea
JOIN PortfolioProject01..CovidVaccinations vac
    ON dea.country = vac.country
    AND dea.date = vac.date
WHERE dea.continent IS NOT NULL
    AND dea.new_deaths IS NOT NULL
    AND vac.new_vaccinations IS NOT NULL
GROUP BY dea.date
ORDER BY dea.date ASC

-- Deaths vs vaccinations by country (enables country filter in Tableau)
;WITH CountryLevel AS
(
SELECT
    dea.continent,
    dea.country,
    dea.date,
    dea.population,
    dea.new_deaths,
    vac.new_vaccinations,
    vac.people_vaccinated,
    SUM(CAST(dea.new_deaths AS float))
        OVER (
            PARTITION BY dea.country
            ORDER BY dea.date
        ) AS CumulativeDeaths,
    SUM(CAST(vac.new_vaccinations AS float))
        OVER (
            PARTITION BY dea.country
            ORDER BY dea.date
        ) AS CumulativeVaccinations
FROM PortfolioProject01..CovidDeaths dea
JOIN PortfolioProject01..CovidVaccinations vac
    ON dea.country = vac.country
    AND dea.date = vac.date
WHERE dea.continent IS NOT NULL
    AND dea.new_deaths IS NOT NULL
    AND vac.new_vaccinations IS NOT NULL
)
SELECT
    continent,
    country,
    date,
    population,
    new_deaths                 AS DailyDeaths,
    new_vaccinations           AS DailyVaccinations,
    CumulativeDeaths,
    CumulativeVaccinations,
    (CAST(people_vaccinated AS float) 
        / NULLIF(population, 0)) * 100 AS VaccinationCoveragePercent
FROM CountryLevel
ORDER BY country, date ASC

-- ================================================
-- KPI 1: Total cases & total deaths & death %
-- (Single query -- all three in one row)
-- ================================================
SELECT
    SUM(CAST(new_cases AS float))             AS TotalCases,
    SUM(CAST(new_deaths AS float))            AS TotalDeaths,
    CASE
        WHEN SUM(CAST(new_cases AS float)) = 0 THEN 0
        ELSE (SUM(CAST(new_deaths AS float)) 
            / NULLIF(SUM(CAST(new_cases AS float)), 0)) * 100
    END                                        AS GlobalDeathPercentage
FROM PortfolioProject01..CovidDeaths
WHERE continent IS NOT NULL

-- ================================================
-- KPI 2: Total vaccinations administered globally
-- ================================================
SELECT
    SUM(CAST(new_vaccinations AS float))      AS TotalVaccinationsAdministered,
    MAX(CAST(total_vaccinations AS float))    AS CrossCheckTotal
FROM PortfolioProject01..CovidVaccinations
WHERE continent IS NOT NULL
    AND new_vaccinations IS NOT NULL

-- ================================================
-- KPI 3: People vaccinated vs world population
-- ================================================
SELECT
    SUM(CAST(vac.people_vaccinated AS float)) AS PeopleVaccinatedAtPeak,
    SUM(CAST(dea.population AS float))        AS WorldPopulation,
    (MAX(CAST(vac.people_vaccinated AS float))
        / NULLIF(MAX(CAST(dea.population AS float)), 0)) * 100
                                              AS GlobalVaccinationCoveragePercent
FROM PortfolioProject01..CovidDeaths dea
JOIN PortfolioProject01..CovidVaccinations vac
    ON dea.country = vac.country
    AND dea.date = vac.date
WHERE dea.continent IS NOT NULL
    AND vac.people_vaccinated IS NOT NULL


-- ================================================
-- KPI 4: Combined -- all dashboard KPIs in one query
-- (Use this single query to feed all four KPI tiles)
-- ================================================
SELECT
    SUM(CAST(dea.new_cases AS float))             AS TotalCases,
    SUM(CAST(dea.new_deaths AS float))            AS TotalDeaths,
    CASE
        WHEN SUM(CAST(dea.new_cases AS float)) = 0 THEN 0
        ELSE (SUM(CAST(dea.new_deaths AS float))
            / NULLIF(SUM(CAST(dea.new_cases AS float)), 0)) * 100
    END                                            AS GlobalDeathPercentage,
    SUM(CAST(vac.new_vaccinations AS float))       AS TotalVaccinationsAdministered,
    MAX(CAST(vac.people_vaccinated AS float))      AS PeopleVaccinated,
    (MAX(CAST(vac.people_vaccinated AS float))
        / NULLIF(MAX(CAST(dea.population AS float)), 0)) * 100
                                                   AS GlobalVaccinationCoveragePercent
FROM PortfolioProject01..CovidDeaths dea
JOIN PortfolioProject01..CovidVaccinations vac
    ON dea.country = vac.country
    AND dea.date = vac.date
WHERE dea.continent IS NOT NULL
    AND dea.new_cases IS NOT NULL
    AND dea.new_deaths IS NOT NULL
    AND vac.new_vaccinations IS NOT NULL


-- Sense check -- compare daily sum vs cumulative max approaches
SELECT
    SUM(CAST(new_cases AS float))          AS TotalCases_SumMethod,
    SUM(CAST(new_deaths AS float))         AS TotalDeaths_SumMethod,
    CASE
        WHEN SUM(CAST(new_cases AS float)) = 0 THEN 0
        ELSE (SUM(CAST(new_deaths AS float))
            / NULLIF(SUM(CAST(new_cases AS float)), 0)) * 100
    END                                     AS DeathPct_SumMethod
FROM PortfolioProject01..CovidDeaths
WHERE continent IS NOT NULL
    AND new_cases IS NOT NULL
    AND new_deaths IS NOT NULL
