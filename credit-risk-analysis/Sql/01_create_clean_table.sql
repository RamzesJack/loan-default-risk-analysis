CREATE TABLE credit_applications_clean AS
SELECT
    CASE
        WHEN person_age BETWEEN 16 AND 100 THEN person_age
        ELSE NULL
    END AS person_age,
	person_income,
    person_home_ownership,
	CASE
        WHEN person_emp_length BETWEEN 0 AND 87
             AND person_emp_length <= (person_age - 13)
        THEN person_emp_length
        ELSE NULL
    END AS person_emp_length,
	loan_intent,
    loan_grade,
    loan_amnt,
	CASE
        WHEN loan_int_rate BETWEEN 0 AND 50 THEN loan_int_rate
        ELSE NULL
    END AS loan_int_rate,
	loan_status,
    loan_percent_income,
    cb_person_default_on_file,
    cb_person_cred_hist_length
FROM credit_applications;
