--Общая оценка портфеля
SELECT
    COUNT(*) AS total_loans, --общее чисто кредитов
    SUM(loan_status) AS default_loans, --количество дефолтных кредитов
    COUNT(*) - SUM(loan_status) AS good_loans, --количество качественных кредитов
    100 - ROUND(AVG(loan_status) * 100, 2) AS good_rate_pct, --процент качественных кредитов
    ROUND(AVG(loan_status) * 100, 2) AS default_rate_pct, --процент дефолтных кредитов
    round(avg(loan_amnt)) AS avg_loan_amount --средняя сума кредита
FROM credit_applications_clean;
--Слишком высок процент дефолтных кредитов


--Риск по кредитному рейтингу
SELECT
    loan_grade,
    COUNT(*) AS total_loans,
    ROUND(AVG(loan_status) * 100, 2) AS default_rate_pct,
    ROUND(AVG(loan_amnt), 2) AS avg_loan_amount
FROM credit_applications_clean
GROUP BY loan_grade
ORDER BY default_rate_pct DESC;
--Рейтинги работают(рейтинг А самый низкий процент дефолтных кредитов, рейтинг G самый высокий процент дефолтных кредитов)


--Количество дефолтных кредитов по целям займа
SELECT
    loan_intent,
    COUNT(*) AS total_loans,
    ROUND(AVG(loan_status) * 100, 2) AS default_rate_pct
FROM credit_applications
GROUP BY loan_intent
HAVING COUNT(*) > 500
ORDER BY default_rate_pct DESC;
--На эти цели(DEBTCONSOLIDATION, MEDICAL, HOMEIMPROVEMENT) процент дефолтных кредитов высок(>20%). Стоит ужесточить проверку перед выдачей кредита


--Процент дефолтных кредитов по типу владению недвижимостью
SELECT 
	c.person_home_ownership,
	count(*) AS total_loans,
	round(avg(c.loan_status) * 100, 2) AS default_rate_pct
FROM credit_applications_clean c
GROUP BY c.person_home_ownership 
ORDER BY default_rate_pct DESC 
--Самый большой процент дефолтных кредитов среди тех кто арендует недвижимость и самый маленький процент среди тех кто владеет недвижимостью


--Процент дефолтных кредитов относительно уровня дохода
SELECT 
	CASE 
		WHEN c.person_income <= 38500 THEN 'Low income'
		WHEN c.person_income <= 79200 THEN 'Average income'
		ELSE 'High income'
		END AS income_status,
	COUNT(*) AS total_loans,
    ROUND(AVG(loan_status) * 100, 2) AS default_rate_pct
FROM credit_applications_clean c 
GROUP BY income_status 
ORDER BY default_rate_pct DESC;


--Самые опасные сигменты
SELECT
    loan_grade,
    loan_intent,
    person_home_ownership,
    COUNT(*) AS total_loans,
    ROUND(AVG(loan_status) * 100, 2) AS default_rate_pct
FROM credit_applications
GROUP BY loan_grade, loan_intent, person_home_ownership 
HAVING COUNT(*) > 300
ORDER BY default_rate_pct DESC
LIMIT 20;
--Нужно обратить внимание на заемщиков с кридитным рейтингом D у которых форма владения недвижимость 'АРЕНДА'


--Процент дохода на кредит (стресс-фактор)
SELECT
    CASE
        WHEN loan_percent_income < 0.2 THEN '<20%'
        WHEN loan_percent_income BETWEEN 0.2 AND 0.4 THEN '20–40%'
        ELSE '>40%'
    END AS burden_group,
    COUNT(*) AS total,
    ROUND(AVG(loan_status) * 100, 2) AS default_rate
FROM credit_applications_clean
GROUP BY burden_group
ORDER BY default_rate DESC;



--Доля дефолтов по группам дохода
SELECT
    CASE
        WHEN person_income <= 38500 THEN 'Low income'
        WHEN person_income BETWEEN 38501 AND 79200 THEN 'Mid income'
        ELSE 'High income'
    END AS income_group,
    COUNT(*) AS total_loans,
    ROUND(AVG(loan_status), 2) AS default_rate
FROM credit_applications_clean
GROUP BY income_group
ORDER BY default_rate DESC;


--Ранжирование категорий кредита по риску (RANK)
SELECT 
	c.loan_intent,
	count(*) AS total_loans,
	ROUND(AVG(loan_status) * 100, 2) AS default_rate_pct,
	RANK() OVER(ORDER BY ROUND(AVG(loan_status) * 100, 2) DESC) AS risk_rank
FROM credit_applications_clean c 
GROUP BY c.loan_intent 
ORDER BY risk_rank 


--ТОП-20% самых рискованных клиентов (1 bucket)
WITH ranked_clients AS (
    SELECT
        *,
        NTILE(5) OVER (ORDER BY loan_percent_income DESC) AS risk_bucket
    FROM credit_applications_clean
)
SELECT
    risk_bucket,
    COUNT(*) AS clients,
    ROUND(AVG(loan_status), 2) AS default_rate
FROM ranked_clients
GROUP BY risk_bucket
ORDER BY risk_bucket;

--Кумулятивный Default Rate 
SELECT
    loan_percent_income,
    loan_status,
    ROUND(
        AVG(loan_status) OVER (
            ORDER BY loan_percent_income
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ),
        3
    ) AS cumulative_default_rate
FROM credit_applications_clean
ORDER BY loan_percent_income;


--Самые опасные комбинации(доход, градация)
SELECT
    loan_grade,
    CASE
        WHEN person_income <= 38500 THEN 'Low income'
        WHEN person_income BETWEEN 38501 AND 79200 THEN 'Mid income'
        ELSE 'High income'
    END AS income_group,
    COUNT(*) AS total_loans,
    ROUND(AVG(loan_status), 2) AS default_rate
FROM credit_applications_clean
GROUP BY loan_grade, income_group
HAVING COUNT(*) > 200
ORDER BY default_rate DESC;


--Сегменты, которые дают высокий default_rate, большой обьем клиентов 
SELECT 
	c.loan_intent,
	COUNT(*) AS total_loans,
	ROUND(AVG(loan_status), 2) AS default_rate,
	ROUND(COUNT(*) * AVG(loan_status), 1) AS risk_impact
FROM credit_applications_clean c 
GROUP BY loan_intent 
ORDER BY risk_impact DESC;

--Возрастные когорты и процент дефолтных кредитов 
SELECT 
    CASE 
        WHEN person_age < 25 THEN "18-24"
        WHEN person_age < 35 THEN "25-34"
        WHEN person_age < 45 THEN "35-44"
        WHEN person_age < 55 THEN "45-54"
        ELSE "55+"
    END as age_group,
    COUNT(*) as total_loans,
    ROUND(AVG(loan_status) * 100, 2) as default_rate
FROM credit_applications_clean c 
GROUP BY age_group;






