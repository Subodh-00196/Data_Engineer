/*
================================================================================
              SNOWFLAKE SQL - DATA ENGINEER INTERVIEW GUIDE
================================================================================
Comprehensive Snowflake SQL examples for Data Engineering interviews
All examples use Snowflake syntax only.
Last Updated: November 2026
================================================================================

TABLE OF CONTENTS:
 1. BASIC QUERIES & FILTERING
 2. JOINS (INNER, LEFT, RIGHT, FULL, CROSS, SELF, ANTI, SEMI)
 3. AGGREGATIONS & GROUP BY
 4. SET OPERATORS (UNION, INTERSECT, EXCEPT / MINUS)
 5. SUBQUERIES & NESTED QUERIES
 6. COMMON TABLE EXPRESSIONS (CTEs) & HIERARCHICAL QUERIES
 7. WINDOW FUNCTIONS & QUALIFY
 8. DATE & TIME FUNCTIONS
 9. STRING FUNCTIONS
10. SEMI-STRUCTURED DATA & EXPLOSION (FLATTEN)
      10.1 Array            -> Rows -> Array
      10.2 Delimited String -> Rows -> String
      10.3 Nested JSON      -> Rows
11. PIVOT & UNPIVOT
12. DATA MANIPULATION (INSERT, UPDATE, DELETE, MERGE)
13. DATA DEDUPLICATION
14. INCREMENTAL LOADS (WATERMARK, STREAMS & TASKS)
15. ADVANCED PATTERNS & INTERVIEW QUESTIONS
16. DDL & SNOWFLAKE OBJECTS (CONSTRAINTS, CLUSTERING, VIEWS, TIME TRAVEL)
17. DATABASE CONCEPTS (ACID, NORMALIZATION, SCD, SNOWFLAKE ARCHITECTURE)
================================================================================
*/

-- ============================================================================
-- 1. BASIC QUERIES & FILTERING
-- ============================================================================

/* Logical Execution Order:
   FROM -> JOIN -> WHERE -> GROUP BY -> HAVING -> WINDOW -> QUALIFY -> SELECT -> DISTINCT -> ORDER BY -> LIMIT */

-- Basic SELECT
SELECT column1, column2 FROM table_name;

-- WHERE clause
SELECT * FROM employees WHERE salary > 50000;

-- Multiple conditions
SELECT * FROM employees
WHERE salary > 50000 AND department = 'Sales' AND status = 'Active';

-- IN operator
SELECT * FROM employees WHERE department IN ('Sales', 'Marketing', 'IT');

-- BETWEEN operator (inclusive)
SELECT * FROM orders WHERE order_date BETWEEN '2023-01-01'::DATE AND '2023-12-31'::DATE;

-- LIKE (case-sensitive) / ILIKE (case-insensitive)
SELECT * FROM customers WHERE name LIKE 'A%';              -- Starts with A
SELECT * FROM customers WHERE email ILIKE '%@gmail.com';   -- Ends with @gmail.com (any case)
SELECT * FROM customers WHERE name LIKE '%son%';           -- Contains 'son'
SELECT * FROM customers WHERE name LIKE ANY ('A%', 'B%');  -- Matches any pattern

-- IS NULL / IS NOT NULL
SELECT * FROM employees WHERE manager_id IS NULL;
SELECT * FROM employees WHERE email IS NOT NULL;

-- NULL-safe equality
SELECT * FROM employees WHERE manager_id IS NOT DISTINCT FROM 100;
SELECT * FROM employees WHERE EQUAL_NULL(manager_id, 100);

-- DISTINCT
SELECT DISTINCT department FROM employees;

-- ORDER BY
SELECT * FROM employees ORDER BY salary DESC;
SELECT * FROM employees ORDER BY department ASC, salary DESC NULLS LAST;

-- LIMIT / TOP / OFFSET
SELECT * FROM employees ORDER BY salary DESC LIMIT 10;
SELECT * FROM employees ORDER BY salary DESC LIMIT 10 OFFSET 20;
SELECT TOP 10 * FROM employees ORDER BY salary DESC;

-- Sampling
SELECT * FROM employees SAMPLE (10);        -- ~10% of rows
SELECT * FROM employees SAMPLE (100 ROWS);  -- fixed number of rows

-- Conditional expressions
SELECT
    name,
    CASE WHEN salary >= 100000 THEN 'High'
         WHEN salary >= 50000  THEN 'Medium'
         ELSE 'Low' END                    AS salary_band,
    IFF(status = 'Active', 1, 0)           AS is_active,                --IFF(condition, value_if_true, value_if_false)
    NVL(bonus, 0)                          AS bonus,                    --NVL(value, replacement)  NVL() replaces NULL with another value
    COALESCE(phone_number, 'No Phone')     AS phone_number,
    NULLIF(commission, 0)                  AS commission                --NULLIF(A, B) If A equals B, return NULL. Otherwise return A
FROM employees;

-- ============================================================================
-- 2. JOINS
-- ============================================================================

/* INNER JOIN - Returns matching rows from both tables */
SELECT e.name, d.department_name
FROM employees e
INNER JOIN departments d ON e.department_id = d.department_id;

/* LEFT JOIN - All rows from left table + matching rows from right */
SELECT e.name, d.department_name
FROM employees e
LEFT JOIN departments d ON e.department_id = d.department_id;

/* RIGHT JOIN - All rows from right table + matching rows from left */
SELECT e.name, d.department_name
FROM employees e
RIGHT JOIN departments d ON e.department_id = d.department_id;

/* FULL OUTER JOIN - All rows from both tables */
SELECT e.name, d.department_name
FROM employees e
FULL OUTER JOIN departments d ON e.department_id = d.department_id;

/* CROSS JOIN - Cartesian product */
SELECT * FROM table1 CROSS JOIN table2;

/* SELF JOIN - Employee and their manager */
SELECT e1.emp_name AS employee, e2.emp_name AS manager
FROM employees e1
LEFT JOIN employees e2 ON e1.manager_id = e2.emp_id;

/* Multiple JOIN conditions */
SELECT *
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id AND o.region = c.region;

/* USING clause (same column name in both tables) */
SELECT *
FROM employees
JOIN departments USING (department_id);

/* ANTI JOIN - Rows in left table not in right table */
SELECT e.*
FROM employees e
LEFT JOIN departments d ON e.department_id = d.department_id
WHERE d.department_id IS NULL;

/* SEMI JOIN - Rows in left table that have a match (no duplication) */
SELECT e.*
FROM employees e
WHERE EXISTS (SELECT 1 FROM departments d WHERE d.department_id = e.department_id);

/* ASOF JOIN - Match each row to the closest preceding row (time series) */
SELECT t.trade_id, t.trade_ts, t.symbol, q.bid, q.ask
FROM trades t
ASOF JOIN quotes q
    MATCH_CONDITION (t.trade_ts >= q.quote_ts)
    ON t.symbol = q.symbol;

-- ============================================================================
-- 3. AGGREGATIONS & GROUP BY
-- ============================================================================

/* Basic Aggregations */
SELECT
    COUNT(*)                   AS total_employees,
    COUNT(DISTINCT department) AS unique_departments,
    SUM(salary)                AS total_salary,
    AVG(salary)                AS average_salary,
    MAX(salary)                AS max_salary,
    MIN(salary)                AS min_salary,
    MEDIAN(salary)             AS median_salary,
    APPROX_COUNT_DISTINCT(email) AS approx_unique_emails
FROM employees;

/* GROUP BY */
SELECT department, COUNT(*) AS employee_count, AVG(salary) AS avg_salary
FROM employees
GROUP BY department;

/* GROUP BY ALL - groups by every non-aggregate column in SELECT */
SELECT department, job_title, COUNT(*) AS cnt
FROM employees
GROUP BY ALL;

/* HAVING - Filter after aggregation */
SELECT department, COUNT(*) AS employee_count
FROM employees
GROUP BY department
HAVING COUNT(*) > 10;

/* GROUP BY with multiple columns */
SELECT department, job_title, COUNT(*) AS cnt
FROM employees
GROUP BY department, job_title;

/* ROLLUP / CUBE / GROUPING SETS - subtotals */
SELECT department, job_title, SUM(salary) AS total_salary
FROM employees
GROUP BY ROLLUP (department, job_title);

SELECT department, job_title, SUM(salary) AS total_salary
FROM employees
GROUP BY GROUPING SETS ((department), (job_title), ());

/* LISTAGG - Concatenate values into a string */
SELECT
    department,
    LISTAGG(name, ', ') WITHIN GROUP (ORDER BY name) AS employee_names
FROM employees
GROUP BY department;

/* ARRAY_AGG - Collect values into an array */
SELECT department, ARRAY_AGG(DISTINCT name) AS employee_array
FROM employees
GROUP BY department;

/* Count NULL values / conditional counts */
SELECT
    COUNT(*)                     AS total_rows,
    COUNT_IF(salary IS NULL)     AS null_salary_count,
    COUNT_IF(email IS NULL)      AS null_email_count,
    SUM(IFF(status = 'Active', 1, 0)) AS active_count
FROM employees;

/* MAX_BY / MIN_BY - value of one column at max/min of another */  
SELECT
    department,
    MAX_BY(name, salary) AS top_earner,               -- MAX_BY(value_to_return, value_to_compare)
    MIN_BY(name, salary) AS lowest_earner
FROM employees
GROUP BY department;

-- ============================================================================
-- 4. SET OPERATORS
-- ============================================================================

/* UNION - combine and remove duplicates */
SELECT customer_id FROM online_orders
UNION
SELECT customer_id FROM store_orders;

/* UNION ALL - combine and keep duplicates (faster) */
SELECT customer_id FROM online_orders
UNION ALL
SELECT customer_id FROM store_orders;

/* UNION ALL BY NAME - match columns by name instead of position */
SELECT id, name FROM table_a
UNION ALL BY NAME
SELECT name, id FROM table_b;

/* INTERSECT - rows in both */
SELECT customer_id FROM online_orders
INTERSECT
SELECT customer_id FROM store_orders;

/* EXCEPT / MINUS - rows in first, not in second */
SELECT customer_id FROM online_orders
EXCEPT
SELECT customer_id FROM store_orders;

SELECT customer_id FROM online_orders
MINUS
SELECT customer_id FROM store_orders;

-- ============================================================================
-- 5. SUBQUERIES & NESTED QUERIES
-- ============================================================================

/* Subquery in WHERE clause */
SELECT name, salary
FROM employees
WHERE salary > (SELECT AVG(salary) FROM employees);

/* Subquery in SELECT clause */
SELECT
    name,
    salary,
    (SELECT AVG(salary) FROM employees)          AS avg_salary,
    salary - (SELECT AVG(salary) FROM employees) AS diff_from_avg
FROM employees;

/* Correlated Subquery */
SELECT e1.name, e1.department, e1.salary
FROM employees e1
WHERE e1.salary > (
    SELECT AVG(e2.salary)
    FROM employees e2
    WHERE e2.department = e1.department
);

/* EXISTS */
SELECT c.customer_name
FROM customers c
WHERE EXISTS (SELECT 1 FROM orders o WHERE o.customer_id = c.customer_id);

/* NOT EXISTS (NULL-safe, preferred over NOT IN) */
SELECT c.customer_name
FROM customers c
WHERE NOT EXISTS (SELECT 1 FROM orders o WHERE o.customer_id = c.customer_id);

/* IN with subquery */
SELECT name FROM employees
WHERE department_id IN (SELECT department_id FROM departments WHERE location = 'New York');

/* ALL operator */
SELECT name, salary
FROM employees
WHERE salary > ALL (SELECT salary FROM employees WHERE department = 'Sales');

/* ANY operator */
SELECT name, salary
FROM employees
WHERE salary > ANY (SELECT salary FROM employees WHERE department = 'Sales');

-- ============================================================================
-- 6. COMMON TABLE EXPRESSIONS (CTEs) & HIERARCHICAL QUERIES
-- ============================================================================

/* Basic CTE */
WITH average_transaction AS (
    SELECT
        cu.customer_name,
        ROUND(AVG(tr.amount), 2) AS avg_transaction,
        COUNT(*)                 AS transaction_count
    FROM customers cu
    JOIN transactions tr ON cu.customer_id = tr.customer_id
    WHERE tr.transaction_date BETWEEN '2023-09-01'::DATE AND '2023-09-30'::DATE
    GROUP BY cu.customer_name
)
SELECT customer_name, avg_transaction
FROM average_transaction
WHERE transaction_count > 5;

/* Multiple CTEs */
WITH
sales_summary AS (
    SELECT product_id, SUM(quantity) AS total_quantity
    FROM sales
    GROUP BY product_id
),
product_info AS (
    SELECT product_id, product_name, category
    FROM products
)
SELECT p.product_name, p.category, s.total_quantity
FROM product_info p
JOIN sales_summary s ON p.product_id = s.product_id;

/* Top to Bottom - Employee.Manager_Id = Manager.Employee_Id
   Bottom to Top - Manager.Manager_Id  = Employee.Employee_Id */

/* RECURSIVE CTE - Employee Hierarchy (top to bottom) */
WITH RECURSIVE employee_hierarchy AS (
    -- Anchor member: top-level managers
    SELECT employee_id, employee_name, manager_id, 1 AS lvl
    FROM employees
    WHERE manager_id IS NULL

    UNION ALL

    -- Recursive member: employees reporting to managers
    SELECT e.employee_id, e.employee_name, e.manager_id, eh.lvl + 1
    FROM employees e
    INNER JOIN employee_hierarchy eh ON e.manager_id = eh.employee_id
)
SELECT * FROM employee_hierarchy;

/* All employees under a specific manager */
WITH RECURSIVE employee_hierarchy AS (
    SELECT emp_id, emp_name, manager_id
    FROM employees
    WHERE emp_id = 7  -- Starting manager

    UNION ALL

    SELECT e.emp_id, e.emp_name, e.manager_id
    FROM employees e
    INNER JOIN employee_hierarchy eh ON e.manager_id = eh.emp_id
)
SELECT * FROM employee_hierarchy;

/* Hierarchical Path (bottom to top: employee -> manager -> ... -> CEO) */
WITH RECURSIVE employee_path AS (
    SELECT emp_id, emp_name, manager_id, emp_name::VARCHAR AS path
    FROM employees
    WHERE emp_id = 1

    UNION ALL

    SELECT e.emp_id, e.emp_name, e.manager_id, ep.path || ' -> ' || e.emp_name
    FROM employees e
    INNER JOIN employee_path ep ON e.emp_id = ep.manager_id
)
SELECT * FROM employee_path;

/* CONNECT BY - Snowflake alternative for hierarchies */
SELECT
    emp_id,
    emp_name,
    manager_id,
    LEVEL                                  AS lvl,
    SYS_CONNECT_BY_PATH(emp_name, ' -> ')  AS path
FROM employees
START WITH manager_id IS NULL
CONNECT BY PRIOR emp_id = manager_id
ORDER BY path;

/* Count Direct Reports for Each Manager */
SELECT m.emp_name AS manager, COUNT(e.emp_id) AS direct_reports
FROM employees e
JOIN employees m ON e.manager_id = m.emp_id
GROUP BY m.emp_name
ORDER BY direct_reports DESC;

-- ============================================================================
-- 7. WINDOW FUNCTIONS & QUALIFY (VERY IMPORTANT FOR INTERVIEWS)
-- ============================================================================

/* ROW_NUMBER - Unique sequential number */
SELECT
    name, department, salary,
    ROW_NUMBER() OVER (PARTITION BY department ORDER BY salary DESC) AS row_num
FROM employees;

/* RANK - Rank with gaps (1,2,2,4) */
SELECT
    name, department, salary,
    RANK() OVER (PARTITION BY department ORDER BY salary DESC) AS rnk
FROM employees;

/* DENSE_RANK - Rank without gaps (1,2,2,3) */
SELECT
    name, department, salary,
    DENSE_RANK() OVER (PARTITION BY department ORDER BY salary DESC) AS dense_rnk
FROM employees;

/* LAG - Previous row value */
SELECT
    sale_id, sale_date, amount,
    LAG(amount, 1) OVER (ORDER BY sale_date) AS previous_amount
FROM sales;

/* LEAD - Next row value */
SELECT
    sale_id, sale_date, amount,
    LEAD(amount, 1) OVER (ORDER BY sale_date) AS next_amount
FROM sales;

/* Running Total / Cumulative Sum */
SELECT
    sale_date, amount,
    SUM(amount) OVER (ORDER BY sale_date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total
FROM sales;

/* Running Total with reset per group */
SELECT
    category, txn_date, amount,
    SUM(amount) OVER (PARTITION BY category ORDER BY txn_date) AS running_total
FROM transactions;

/* Moving Average (last 3 rows) */
SELECT
    sale_date, amount,
    AVG(amount) OVER (ORDER BY sale_date ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS three_day_avg
FROM sales;

/* Percent of total */
SELECT
    department, name, salary,
    RATIO_TO_REPORT(salary) OVER (PARTITION BY department) AS pct_of_dept              -- What percentage of my group's total does this row contribute?
FROM employees;

/* NTILE - Divide into N buckets */
SELECT
    name, salary,
    NTILE(4) OVER (ORDER BY salary) AS quartile
FROM employees;

/* FIRST_VALUE and LAST_VALUE */
SELECT
    name, department, salary,
    FIRST_VALUE(salary) OVER (PARTITION BY department ORDER BY salary) AS min_dept_salary,
    LAST_VALUE(salary)  OVER (PARTITION BY department ORDER BY salary
        ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING)      AS max_dept_salary
FROM employees;

/* QUALIFY - Filter on window function results (no subquery needed) */
SELECT name, department, salary
FROM employees
QUALIFY DENSE_RANK() OVER (PARTITION BY department ORDER BY salary DESC) = 1;

/* Find Nth (2nd) Highest Salary by Department */
-- Method 1: DENSE_RANK + QUALIFY
SELECT department, salary AS second_highest_salary
FROM employees
QUALIFY DENSE_RANK() OVER (PARTITION BY department ORDER BY salary DESC) = 2;

-- Method 2: DENSE_RANK in subquery
SELECT department, salary AS second_highest_salary
FROM (
    SELECT department, salary,
           DENSE_RANK() OVER (PARTITION BY department ORDER BY salary DESC) AS rnk
    FROM employees
) ranked_salaries
WHERE rnk = 2;

-- Method 3: Correlated subquery
SELECT e1.department, MAX(e1.salary) AS second_highest_salary
FROM employees e1
WHERE e1.salary < (
    SELECT MAX(e2.salary)
    FROM employees e2
    WHERE e2.department = e1.department
)
GROUP BY e1.department;

-- ============================================================================
-- 8. DATE & TIME FUNCTIONS
-- ============================================================================

/* Current Date and Time */
SELECT
    CURRENT_DATE()      AS today,
    CURRENT_TIMESTAMP() AS now_ltz,
    SYSDATE()           AS now_utc_ntz;

/* Casting / Parsing */
SELECT
    '2025-01-05'::DATE                          AS d1,
    TO_DATE('01/05/2025', 'MM/DD/YYYY')         AS d2,
    TRY_TO_DATE('not a date')                   AS d3,   -- returns NULL instead of error
    TO_TIMESTAMP_NTZ('2025-01-05 10:30:00')     AS ts;

/* Date Arithmetic */
SELECT DATEADD(DAY, 10, '2025-01-05'::DATE)     AS new_date;        -- Add 10 days
SELECT DATEADD(MONTH, -6, CURRENT_DATE())       AS six_months_ago;
SELECT '2025-01-05'::DATE + 10                  AS new_date_alt;

/* Date Difference */
SELECT DATEDIFF(DAY, '2025-01-01'::DATE, '2025-01-05'::DATE) AS date_difference;  -- 4
SELECT '2025-01-05'::DATE - '2025-01-01'::DATE               AS date_difference;  -- 4

/* Extract Date Parts */
SELECT
    YEAR(order_date)               AS yr,
    MONTH(order_date)              AS mth,
    DAY(order_date)                AS dy,
    QUARTER(order_date)            AS qtr,
    WEEKOFYEAR(order_date)         AS wk,
    DAYNAME(order_date)            AS day_name,
    DATE_PART(DAYOFWEEK, order_date) AS day_of_week,
    EXTRACT(YEAR FROM order_date)  AS yr_extract
FROM orders;

/* Truncate / Period boundaries */
SELECT
    DATE_TRUNC('MONTH', order_date)  AS month_start,
    LAST_DAY(order_date)             AS month_end,
    DATE_TRUNC('WEEK', order_date)   AS week_start
FROM orders;

/* Format Date */
SELECT TO_CHAR(CURRENT_DATE(), 'YYYY-MM-DD') AS formatted_date;
SELECT TO_VARCHAR(CURRENT_TIMESTAMP(), 'YYYY-MM-DD HH24:MI:SS') AS formatted_ts;

/* Time zones */
SELECT CONVERT_TIMEZONE('UTC', 'America/New_York', '2025-01-05 12:00:00'::TIMESTAMP_NTZ) AS ny_time;

/* Generate a date spine (calendar table) */
SELECT DATEADD(DAY, SEQ4(), '2025-01-01'::DATE) AS cal_date
FROM TABLE(GENERATOR(ROWCOUNT => 365));

/* Customers who ordered in last 6 months */
SELECT customer_id, COUNT(*) AS order_count
FROM orders
WHERE order_date >= DATEADD(MONTH, -6, CURRENT_DATE())
GROUP BY customer_id
ORDER BY order_count DESC;

/* Average days between transactions (window first, then aggregate) */
WITH txn_gaps AS (
    SELECT
        t.customer_id,
        DATEDIFF(DAY,
                 LAG(t.txn_date) OVER (PARTITION BY t.customer_id ORDER BY t.txn_date),
                 t.txn_date) AS days_between
    FROM transactions t
    WHERE t.txn_date >= DATEADD(YEAR, -1, CURRENT_DATE())
)
SELECT c.customer_id, c.name, AVG(g.days_between) AS avg_days_between
FROM customers c
JOIN txn_gaps g ON c.customer_id = g.customer_id
GROUP BY c.customer_id, c.name;

/* Consecutive login days streak (gaps & islands) */
WITH d AS (
    SELECT DISTINCT emp_id, login_dt::DATE AS login_dt
    FROM emp_logins
),
grp AS (
    SELECT
        emp_id,
        login_dt,
        DATEADD(DAY, -ROW_NUMBER() OVER (PARTITION BY emp_id ORDER BY login_dt), login_dt) AS grp_key
    FROM d
),
streaks AS (
    SELECT emp_id, grp_key, COUNT(*) AS streak_days
    FROM grp
    GROUP BY emp_id, grp_key
)
SELECT emp_id, MAX(streak_days) AS longest_streak
FROM streaks
GROUP BY emp_id
HAVING MAX(streak_days) >= 5;

-- ============================================================================
-- 9. STRING FUNCTIONS
-- ============================================================================

/* CONCAT / || */
SELECT CONCAT(first_name, ' ', last_name) AS full_name FROM employees;
SELECT first_name || ' ' || last_name     AS full_name FROM employees;
SELECT CONCAT_WS(' ', first_name, middle_name, last_name) AS full_name FROM employees;

/* SUBSTR / SUBSTRING */
SELECT SUBSTR(name, 1, 3) AS short_name FROM employees;

/* UPPER / LOWER / INITCAP */
SELECT UPPER(name) AS upper_name, LOWER(name) AS lower_name, INITCAP(name) AS proper_name FROM employees;

/* TRIM / LTRIM / RTRIM */
SELECT TRIM(name) AS trimmed_name, LTRIM(code, '0') AS no_leading_zeros FROM employees;

/* REPLACE / TRANSLATE */
SELECT REPLACE(phone, '-', '')            AS clean_phone FROM employees;
SELECT TRANSLATE(phone, '()- ', '')        AS clean_phone FROM employees;

/* LENGTH / LEN */
SELECT name, LENGTH(name) AS name_length FROM employees;

/* POSITION / CHARINDEX */
SELECT POSITION('@' IN email) AS at_position FROM employees;
SELECT CHARINDEX('@', email)  AS at_position FROM employees;

/* LEFT / RIGHT */
SELECT LEFT(name, 3) AS first_three, RIGHT(name, 3) AS last_three FROM employees;

/* LPAD / RPAD */
SELECT LPAD(emp_id::VARCHAR, 8, '0') AS padded_id FROM employees;

/* SPLIT_PART / STRTOK */
SELECT SPLIT_PART(email, '@', 1) AS username, SPLIT_PART(email, '@', 2) AS domain FROM employees;
SELECT STRTOK(full_address, ',', 2) AS city FROM customers;

/* CONTAINS / STARTSWITH / ENDSWITH */
SELECT * FROM employees WHERE CONTAINS(email, 'elevance') AND ENDSWITH(email, '.com');

/* Regular expressions */
SELECT
    REGEXP_REPLACE(phone, '[^0-9]', '')      AS digits_only,
    REGEXP_SUBSTR(email, '@(.*)$', 1, 1, 'e') AS email_domain,
    REGEXP_COUNT(notes, 'error', 1, 'i')     AS error_mentions
FROM employees
WHERE email RLIKE '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$';

/* Hashing (surrogate keys / change detection) */
SELECT
    MD5(CONCAT_WS('|', first_name, last_name, email)) AS row_md5,
    SHA2(email, 256)                                  AS email_sha256,
    HASH(first_name, last_name, email)                AS row_hash
FROM employees;

-- ============================================================================
-- 10. SEMI-STRUCTURED DATA & EXPLOSION (FLATTEN)
-- ============================================================================

/*
FLATTEN explodes an ARRAY / OBJECT / VARIANT into one row per element.
Output columns: SEQ, KEY, PATH, INDEX (0-based for arrays), VALUE, THIS
   - OUTER => TRUE keeps the source row when the array is empty or NULL
   - RECURSIVE => TRUE flattens all nested levels

Re-aggregation:
   - ARRAY_AGG(...) WITHIN GROUP (ORDER BY ...)   -> rows back to ARRAY
   - LISTAGG(..., delim) WITHIN GROUP (ORDER BY ...) -> rows back to STRING
*/

-- ----------------------------------------------------------------------------
-- 10.1 ARRAY -> ROWS -> ARRAY
-- ----------------------------------------------------------------------------

/* Step 1: ARRAY -> ROWS (explode) */
WITH src AS (
    SELECT 1 AS order_id, ARRAY_CONSTRUCT('apple', 'banana', 'cherry') AS items
    UNION ALL
    SELECT 2, ARRAY_CONSTRUCT('mango', 'kiwi')
    UNION ALL
    SELECT 3, ARRAY_CONSTRUCT()                       -- empty array
)
SELECT
    s.order_id,
    f.index           AS item_pos,
    f.value::STRING   AS item
FROM src s,
     LATERAL FLATTEN(INPUT => s.items, OUTER => TRUE) f
ORDER BY s.order_id, f.index;
/*
ORDER_ID | ITEM_POS | ITEM
---------+----------+--------
1        | 0        | apple
1        | 1        | banana
1        | 2        | cherry
2        | 0        | mango
2        | 1        | kiwi
3        | NULL     | NULL      <- kept because OUTER => TRUE
*/

/* Step 2: ROWS -> ARRAY (re-aggregate, preserving original order) */
WITH src AS (
    SELECT 1 AS order_id, ARRAY_CONSTRUCT('apple', 'banana', 'cherry') AS items
    UNION ALL
    SELECT 2, ARRAY_CONSTRUCT('mango', 'kiwi')
),
exploded AS (
    SELECT s.order_id, f.index AS item_pos, f.value::STRING AS item
    FROM src s,
         LATERAL FLATTEN(INPUT => s.items) f
)
SELECT
    order_id,
    ARRAY_AGG(item) WITHIN GROUP (ORDER BY item_pos) AS items_rebuilt
FROM exploded
GROUP BY order_id
ORDER BY order_id;
/*
ORDER_ID | ITEMS_REBUILT
---------+-----------------------------------
1        | ["apple", "banana", "cherry"]
2        | ["mango", "kiwi"]
*/

/* Full round trip with transformation: explode -> filter/transform -> rebuild */
WITH src AS (
    SELECT 1 AS order_id, ARRAY_CONSTRUCT('apple', 'banana', 'apple', 'cherry') AS items
    UNION ALL
    SELECT 2, ARRAY_CONSTRUCT('mango', 'kiwi')
)
SELECT
    s.order_id,
    ARRAY_AGG(UPPER(f.value::STRING)) WITHIN GROUP (ORDER BY f.index)          AS items_upper,
    ARRAY_AGG(DISTINCT f.value::STRING) WITHIN GROUP (ORDER BY f.value::STRING) AS items_distinct_sorted,
    ARRAY_AGG(IFF(f.value::STRING <> 'banana', f.value::STRING, NULL))
        WITHIN GROUP (ORDER BY f.index)                                         AS items_without_banana
FROM src s,
     LATERAL FLATTEN(INPUT => s.items) f
GROUP BY s.order_id
ORDER BY s.order_id;

/* Array of objects -> rows -> array of a single attribute */
WITH src AS (
    SELECT
        101 AS customer_id,
        PARSE_JSON('[{"sku":"A1","qty":2},{"sku":"B7","qty":1},{"sku":"C3","qty":5}]') AS line_items
)
SELECT
    s.customer_id,
    ARRAY_AGG(f.value:sku::STRING) WITHIN GROUP (ORDER BY f.index) AS skus,
    SUM(f.value:qty::INT)                                          AS total_qty
FROM src s,
     LATERAL FLATTEN(INPUT => s.line_items) f
GROUP BY s.customer_id;

-- ----------------------------------------------------------------------------
-- 10.2 DELIMITED STRING -> ROWS -> STRING
-- ----------------------------------------------------------------------------

/* Step 1a: DELIMITED STRING -> ROWS using SPLIT_TO_TABLE (INDEX is 1-based) */
WITH src AS (
    SELECT * FROM VALUES
        (1, 'SQL,Python,Spark'),
        (2, 'Java, Scala'),
        (3, 'Snowflake')
    AS t(emp_id, skills)
)
SELECT
    s.emp_id,
    st.index           AS skill_pos,
    TRIM(st.value)     AS skill
FROM src s,
     TABLE(SPLIT_TO_TABLE(s.skills, ',')) st
ORDER BY s.emp_id, st.index;
/*
EMP_ID | SKILL_POS | SKILL
-------+-----------+-----------
1      | 1         | SQL
1      | 2         | Python
1      | 3         | Spark
2      | 1         | Java
2      | 2         | Scala
3      | 1         | Snowflake
*/

/* Step 1b: DELIMITED STRING -> ROWS using SPLIT + FLATTEN (INDEX is 0-based) */
WITH src AS (
    SELECT * FROM VALUES
        (1, 'SQL,Python,Spark'),
        (2, 'Java, Scala')
    AS t(emp_id, skills)
)
SELECT
    s.emp_id,
    f.index                AS skill_pos,
    TRIM(f.value::STRING)  AS skill
FROM src s,
     LATERAL FLATTEN(INPUT => SPLIT(s.skills, ',')) f
ORDER BY s.emp_id, f.index;

/* Step 2: ROWS -> DELIMITED STRING (re-aggregate, preserving original order) */
WITH src AS (
    SELECT * FROM VALUES
        (1, 'SQL,Python,Spark'),
        (2, 'Java, Scala'),
        (3, 'Snowflake')
    AS t(emp_id, skills)
),
exploded AS (
    SELECT s.emp_id, st.index AS skill_pos, TRIM(st.value) AS skill
    FROM src s,
         TABLE(SPLIT_TO_TABLE(s.skills, ',')) st
)
SELECT
    emp_id,
    LISTAGG(skill, '|') WITHIN GROUP (ORDER BY skill_pos) AS skills_rebuilt
FROM exploded
GROUP BY emp_id
ORDER BY emp_id;
/*
EMP_ID | SKILLS_REBUILT
-------+--------------------
1      | SQL|Python|Spark
2      | Java|Scala
3      | Snowflake
*/

/* Full round trip with transformation: trim, dedupe, sort, change delimiter */
WITH src AS (
    SELECT * FROM VALUES
        (1, ' sql , python,SQL ,spark '),
        (2, 'java;scala;java')
    AS t(emp_id, skills)
),
normalized AS (
    SELECT emp_id, REPLACE(skills, ';', ',') AS skills FROM src
)
SELECT
    n.emp_id,
    LISTAGG(DISTINCT UPPER(TRIM(st.value)), ', ')
        WITHIN GROUP (ORDER BY UPPER(TRIM(st.value)))  AS skills_clean
FROM normalized n,
     TABLE(SPLIT_TO_TABLE(n.skills, ',')) st
WHERE TRIM(st.value) <> ''
GROUP BY n.emp_id
ORDER BY n.emp_id;
/*
EMP_ID | SKILLS_CLEAN
-------+----------------------
1      | PYTHON, SPARK, SQL
2      | JAVA, SCALA
*/

/* Shortcuts without exploding: string <-> array conversion */
SELECT
    SPLIT('a,b,c', ',')                                   AS str_to_array,      -- ["a","b","c"]
    STRTOK_TO_ARRAY('a b  c', ' ')                        AS tok_to_array,      -- ["a","b","c"]
    ARRAY_TO_STRING(ARRAY_CONSTRUCT('a', 'b', 'c'), '|')  AS array_to_str,      -- a|b|c
    ARRAY_SIZE(SPLIT('a,b,c', ','))                       AS element_count,     -- 3
    ARRAY_CONTAINS('b'::VARIANT, SPLIT('a,b,c', ','))     AS has_b;             -- TRUE

-- ----------------------------------------------------------------------------
-- 10.3 NESTED JSON -> ROWS
-- ----------------------------------------------------------------------------

/* Explode multiple nested levels with chained LATERAL FLATTEN */
WITH raw AS (
    SELECT PARSE_JSON('{
        "customer_id": 101,
        "orders": [
            {"order_id": "O1", "items": [{"sku": "A1", "qty": 2}, {"sku": "B7", "qty": 1}]},
            {"order_id": "O2", "items": [{"sku": "C3", "qty": 5}]}
        ]
    }') AS payload
)
SELECT
    r.payload:customer_id::INT   AS customer_id,
    o.value:order_id::STRING     AS order_id,
    i.value:sku::STRING          AS sku,
    i.value:qty::INT             AS qty
FROM raw r,
     LATERAL FLATTEN(INPUT => r.payload:orders) o,
     LATERAL FLATTEN(INPUT => o.value:items)    i;

/* Explode OBJECT keys/values */
SELECT f.key AS attribute, f.value::STRING AS attribute_value
FROM (SELECT PARSE_JSON('{"color":"red","size":"M","fit":"slim"}') AS attrs) s,
     LATERAL FLATTEN(INPUT => s.attrs) f;

/* Rows -> OBJECT */
SELECT emp_id, OBJECT_AGG(attr_name, attr_value::VARIANT) AS attrs
FROM employee_attributes
GROUP BY emp_id;

-- ============================================================================
-- 11. PIVOT & UNPIVOT
-- ============================================================================

/* PIVOT - Rows to columns */
SELECT *
FROM (
    SELECT student, subject, marks
    FROM student_marks
)
PIVOT (
    SUM(marks) FOR subject IN ('Math', 'Science', 'English')
) AS p (student, math, science, english);

/* Dynamic PIVOT - all distinct values */
SELECT *
FROM (SELECT student, subject, marks FROM student_marks)
PIVOT (SUM(marks) FOR subject IN (ANY ORDER BY subject));

/* Conditional aggregation (portable pivot) */
SELECT
    student,
    SUM(IFF(subject = 'Math',    marks, 0)) AS math,
    SUM(IFF(subject = 'Science', marks, 0)) AS science,
    SUM(IFF(subject = 'English', marks, 0)) AS english
FROM student_marks
GROUP BY student;

/* UNPIVOT - Columns to rows */
SELECT student, subject, marks
FROM student_scores_wide
UNPIVOT (marks FOR subject IN (math, science, english));

-- ============================================================================
-- 12. DATA MANIPULATION (INSERT, UPDATE, DELETE, MERGE)
-- ============================================================================

/* INSERT */
INSERT INTO employees (name, department, salary)
VALUES ('John Doe', 'IT', 75000);

/* INSERT multiple rows */
INSERT INTO employees (name, department, salary)
VALUES
    ('Alice', 'Sales',     65000),
    ('Bob',   'Marketing', 70000);

/* INSERT from SELECT */
INSERT INTO employees_backup
SELECT * FROM employees WHERE hire_date < '2020-01-01'::DATE;

/* INSERT OVERWRITE - truncate and load in one atomic statement */
INSERT OVERWRITE INTO daily_snapshot
SELECT * FROM employees WHERE status = 'Active';

/* Multi-table INSERT */
INSERT ALL
    WHEN salary >= 100000 THEN INTO high_earners (emp_id, salary) VALUES (emp_id, salary)
    WHEN salary <  100000 THEN INTO other_earners (emp_id, salary) VALUES (emp_id, salary)
SELECT emp_id, salary FROM employees;

/* UPDATE */
UPDATE employees
SET salary = salary * 1.1
WHERE department = 'Sales';

/* UPDATE with JOIN (UPDATE ... FROM) */
UPDATE employees e
SET department_name = d.name
FROM departments d
WHERE e.department_id = d.id;

/* DELETE */
DELETE FROM employees WHERE status = 'Inactive';

/* DELETE with JOIN (DELETE ... USING) */
DELETE FROM employees e
USING terminated_employees t
WHERE e.emp_id = t.emp_id;

/* TRUNCATE - Removes all rows, faster than DELETE */
TRUNCATE TABLE temp_table;

/* MERGE / UPSERT - Insert, update, or delete in one statement */
MERGE INTO target_table AS tgt
USING source_table AS src
    ON tgt.id = src.id
WHEN MATCHED AND src.is_deleted = TRUE THEN
    DELETE
WHEN MATCHED THEN
    UPDATE SET
        tgt.column1 = src.column1,
        tgt.column2 = src.column2
WHEN NOT MATCHED THEN
    INSERT (id, column1, column2)
    VALUES (src.id, src.column1, src.column2);

/* MERGE with inline source (upsert literal values) */
MERGE INTO products AS tgt
USING (
    SELECT * FROM VALUES (2, 'Smartphone', 650), (4, 'Smartwatch', 200)
    AS v(product_id, name, price)
) AS src
    ON tgt.product_id = src.product_id
WHEN MATCHED THEN
    UPDATE SET tgt.name = src.name, tgt.price = src.price
WHEN NOT MATCHED THEN
    INSERT (product_id, name, price) VALUES (src.product_id, src.name, src.price);

-- ============================================================================
-- 13. DATA DEDUPLICATION
-- ============================================================================

/* Identify duplicates */
SELECT name, department, salary, COUNT(*) AS cnt
FROM employees
GROUP BY name, department, salary
HAVING COUNT(*) > 1;

/* Remove duplicates in SELECT using ROW_NUMBER */
WITH cte AS (
    SELECT
        emp_id, emp_name, manager_id,
        ROW_NUMBER() OVER (PARTITION BY emp_id, emp_name, manager_id ORDER BY emp_id) AS row_num
    FROM employees
)
SELECT emp_id, emp_name, manager_id
FROM cte
WHERE row_num = 1;

/* Deduplicate using QUALIFY - keep latest record per key */
SELECT *
FROM employees
QUALIFY ROW_NUMBER() OVER (PARTITION BY emp_id ORDER BY updated_at DESC) = 1;

/* Delete duplicates keeping one record (when a unique id column exists) */
DELETE FROM employees
WHERE id NOT IN (
    SELECT MIN(id)
    FROM employees
    GROUP BY name, department, salary
);

/* Physically dedupe a table in place (no unique id needed) */
INSERT OVERWRITE INTO employees
SELECT *
FROM employees
QUALIFY ROW_NUMBER() OVER (PARTITION BY emp_id ORDER BY updated_at DESC) = 1;

/* Exact-duplicate removal */
INSERT OVERWRITE INTO employees
SELECT DISTINCT * FROM employees;

-- ============================================================================
-- 14. INCREMENTAL LOADS (WATERMARK, STREAMS & TASKS)
-- ============================================================================

/* Identify new and updated records */
SELECT *
FROM source_table
WHERE last_updated > (SELECT COALESCE(MAX(last_updated), '1900-01-01'::TIMESTAMP_NTZ) FROM target_table);

/* Insert incremental data */
INSERT INTO target_table (id, column1, column2, last_updated)
SELECT id, column1, column2, last_updated
FROM source_table
WHERE last_updated > (SELECT COALESCE(MAX(last_updated), '1900-01-01'::TIMESTAMP_NTZ) FROM target_table);

/* Incremental load with watermark table */
-- Create watermark table
CREATE TABLE IF NOT EXISTS watermark (
    table_name          VARCHAR(100),
    last_processed_ts   TIMESTAMP_NTZ
);

-- Capture last processed timestamp and new high-water mark in session variables
SET last_wm = (SELECT last_processed_ts FROM watermark WHERE table_name = 'orders');
SET new_wm  = (SELECT MAX(order_ts) FROM source_orders);

-- Load incremental data within the window
INSERT INTO target_orders
SELECT *
FROM source_orders
WHERE order_ts >  $last_wm
  AND order_ts <= $new_wm;

-- Update watermark
UPDATE watermark
SET last_processed_ts = $new_wm
WHERE table_name = 'orders';

/* CDC with STREAMS + TASKS (Snowflake-native incremental processing) */
-- Stream tracks inserts/updates/deletes on the source table
CREATE OR REPLACE STREAM source_orders_stream ON TABLE source_orders;

-- Consume stream changes with MERGE (stream offset advances on commit)
MERGE INTO target_orders AS tgt
USING (
    SELECT *
    FROM source_orders_stream
    WHERE NOT (METADATA$ACTION = 'DELETE' AND METADATA$ISUPDATE)  -- drop the "before" image of updates
) AS src
    ON tgt.order_id = src.order_id
WHEN MATCHED AND src.METADATA$ACTION = 'DELETE' THEN
    DELETE
WHEN MATCHED THEN
    UPDATE SET tgt.amount = src.amount, tgt.order_ts = src.order_ts
WHEN NOT MATCHED AND src.METADATA$ACTION = 'INSERT' THEN
    INSERT (order_id, amount, order_ts) VALUES (src.order_id, src.amount, src.order_ts);

-- Schedule it with a TASK that only runs when the stream has data
CREATE OR REPLACE TASK load_target_orders_task
    WAREHOUSE = transform_wh
    SCHEDULE  = '5 MINUTE'
WHEN SYSTEM$STREAM_HAS_DATA('source_orders_stream')
AS
    INSERT INTO target_orders (order_id, amount, order_ts)
    SELECT order_id, amount, order_ts
    FROM source_orders_stream
    WHERE METADATA$ACTION = 'INSERT';

ALTER TASK load_target_orders_task RESUME;

-- ============================================================================
-- 15. ADVANCED PATTERNS & INTERVIEW QUESTIONS
-- ============================================================================

/* Symmetric Difference between two tables */
(SELECT id, value FROM table_a
 EXCEPT
 SELECT id, value FROM table_b)
UNION ALL
(SELECT id, value FROM table_b
 EXCEPT
 SELECT id, value FROM table_a);

/* Find gaps in sequence */
SELECT
    id,
    LEAD(id) OVER (ORDER BY id)          AS next_id,
    LEAD(id) OVER (ORDER BY id) - id - 1 AS gap_size
FROM table_name
QUALIFY next_id - id > 1;

/* Top N per group */
SELECT product_id, sale_date, amount
FROM sales
QUALIFY ROW_NUMBER() OVER (PARTITION BY product_id ORDER BY amount DESC) <= 3;

/* Employees who have at least one subordinate */
SELECT DISTINCT e1.emp_name
FROM employees e1
JOIN employees e2 ON e1.emp_id = e2.manager_id;

/* Customers with no orders */
SELECT c.customer_id, c.customer_name
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;

/* Employees earning more than their manager */
SELECT e.name AS employee, e.salary AS emp_salary, m.name AS manager, m.salary AS mgr_salary
FROM employees e
JOIN employees m ON e.manager_id = m.emp_id
WHERE e.salary > m.salary;

/* Concatenate members per team */
SELECT
    team,
    LISTAGG(member, ', ') WITHIN GROUP (ORDER BY member) AS members
FROM my_table
GROUP BY team;

/* Year-over-year growth */
WITH yearly AS (
    SELECT YEAR(order_date) AS yr, SUM(amount) AS revenue
    FROM orders
    GROUP BY yr
)
SELECT
    yr,
    revenue,
    LAG(revenue) OVER (ORDER BY yr) AS prev_revenue,
    ROUND(DIV0(revenue - LAG(revenue) OVER (ORDER BY yr), LAG(revenue) OVER (ORDER BY yr)) * 100, 2) AS yoy_pct
FROM yearly;

/* SCD Type 2 - expire changed rows and insert new versions */
MERGE INTO dim_customer AS tgt
USING (
    -- Changed/new rows: one row to expire existing record (join_key = customer_id)
    SELECT s.customer_id AS join_key, s.*
    FROM stg_customer s
    UNION ALL
    -- and one row to insert the new version (join_key = NULL forces NOT MATCHED)
    SELECT NULL AS join_key, s.*
    FROM stg_customer s
    JOIN dim_customer d
      ON d.customer_id = s.customer_id
     AND d.is_current = TRUE
     AND d.row_hash <> s.row_hash
) AS src
    ON tgt.customer_id = src.join_key AND tgt.is_current = TRUE
WHEN MATCHED AND tgt.row_hash <> src.row_hash THEN
    UPDATE SET tgt.is_current = FALSE, tgt.end_date = CURRENT_DATE()
WHEN NOT MATCHED THEN
    INSERT (customer_id, name, city, row_hash, start_date, end_date, is_current)
    VALUES (src.customer_id, src.name, src.city, src.row_hash, CURRENT_DATE(), NULL, TRUE);

-- ============================================================================
-- 16. DDL & SNOWFLAKE OBJECTS
-- ============================================================================

/* Create Table */
CREATE OR REPLACE TABLE employees (
    employee_id    NUMBER        NOT NULL,
    name           VARCHAR(200),
    email          VARCHAR(320),
    department_id  NUMBER,
    salary         NUMBER(12,2),
    status         VARCHAR(20)   DEFAULT 'Active',
    created_at     TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    CONSTRAINT pk_employees PRIMARY KEY (employee_id)
);

/* Constraints - PRIMARY KEY, UNIQUE, FOREIGN KEY are informational (NOT enforced).
   Only NOT NULL is enforced on standard tables. */
ALTER TABLE employees ADD CONSTRAINT uq_employee_email UNIQUE (email);

ALTER TABLE employees
ADD CONSTRAINT fk_department
FOREIGN KEY (department_id) REFERENCES departments (department_id);

/* No traditional indexes on standard tables - use clustering & search optimization */
ALTER TABLE employees CLUSTER BY (department_id, salary);
ALTER TABLE employees ADD SEARCH OPTIMIZATION ON EQUALITY(email);
SELECT SYSTEM$CLUSTERING_INFORMATION('employees', '(department_id, salary)');

/* Audit log - no triggers in Snowflake, use STREAM + TASK */
CREATE OR REPLACE STREAM employees_stream ON TABLE employees;

CREATE OR REPLACE TASK salary_audit_task
    WAREHOUSE = transform_wh
    SCHEDULE  = '1 MINUTE'
WHEN SYSTEM$STREAM_HAS_DATA('employees_stream')
AS
    INSERT INTO audit_log (employee_id, old_salary, new_salary, change_date)
    SELECT n.employee_id, o.salary, n.salary, CURRENT_TIMESTAMP()
    FROM employees_stream n
    JOIN employees_stream o
      ON  o.employee_id      = n.employee_id
      AND o.METADATA$ACTION  = 'DELETE'
      AND o.METADATA$ISUPDATE
    WHERE n.METADATA$ACTION = 'INSERT'
      AND n.METADATA$ISUPDATE
      AND n.salary <> o.salary;

ALTER TASK salary_audit_task RESUME;

/* Create View */
CREATE OR REPLACE VIEW active_employees AS
SELECT employee_id, name, department_id, salary
FROM employees
WHERE status = 'Active';

/* Secure View - hides definition, used for data sharing */
CREATE OR REPLACE SECURE VIEW active_employees_secure AS
SELECT employee_id, name, department_id
FROM employees
WHERE status = 'Active';

/* Materialized View - auto-refreshed by Snowflake (single table, Enterprise Edition) */
CREATE OR REPLACE MATERIALIZED VIEW sales_summary_mv AS
SELECT product_id, SUM(quantity) AS total_quantity, SUM(amount) AS total_amount
FROM sales
GROUP BY product_id;

/* Dynamic Table - declarative pipeline, refreshed to meet a target lag (joins allowed) */
CREATE OR REPLACE DYNAMIC TABLE sales_summary_dt
    TARGET_LAG = '15 minutes'
    WAREHOUSE  = transform_wh
AS
SELECT p.category, SUM(s.amount) AS total_amount
FROM sales s
JOIN products p ON s.product_id = p.product_id
GROUP BY p.category;

/* Transient / Temporary tables (no Fail-safe; cheaper for staging) */
CREATE OR REPLACE TRANSIENT TABLE stg_orders LIKE source_orders;
CREATE OR REPLACE TEMPORARY TABLE tmp_orders AS SELECT * FROM source_orders WHERE 1 = 0;

/* Zero-copy clone */
CREATE OR REPLACE TABLE employees_dev CLONE employees;

/* Time Travel */
SELECT * FROM employees AT (OFFSET => -60 * 5);                               -- 5 minutes ago
SELECT * FROM employees AT (TIMESTAMP => '2026-11-29 09:00:00'::TIMESTAMP_LTZ);
SELECT * FROM employees BEFORE (STATEMENT => '<query_id>');
UNDROP TABLE employees;

/* Explicit transaction */
BEGIN TRANSACTION;
    UPDATE accounts SET balance = balance - 100 WHERE account_id = 1;
    UPDATE accounts SET balance = balance + 100 WHERE account_id = 2;
COMMIT;

/*
================================================================================
17. DATABASE CONCEPTS
================================================================================

ACID PROPERTIES:
- Atomicity:   All or nothing - transaction either completes fully or not at all
- Consistency: Database remains in valid state before and after transaction
- Isolation:   Concurrent transactions don't interfere (Snowflake: READ COMMITTED)
- Durability:  Committed changes are permanent

NORMALIZATION:
- 1NF:  Eliminate repeating groups, atomic values
- 2NF:  Remove partial dependencies
- 3NF:  Remove transitive dependencies
- BCNF: Every determinant is a candidate key

SNOWFLAKE STORAGE & PERFORMANCE (instead of indexes):
- Micro-partitions:     Immutable, compressed columnar files (50-500 MB uncompressed)
- Partition pruning:    Min/max metadata per column skips irrelevant micro-partitions
- Clustering keys:      Co-locate similar values to improve pruning on large tables
- Search optimization:  Speeds up selective point lookups (equality, substring, geo)
- Result cache:         Identical queries return cached results for 24 hours
- Warehouse cache:      Local SSD cache on running virtual warehouses

CONSTRAINTS IN SNOWFLAKE:
- PRIMARY KEY:  Informational only (not enforced)
- FOREIGN KEY:  Informational only (not enforced)
- UNIQUE:       Informational only (not enforced)
- NOT NULL:     Enforced
- DEFAULT:      Provides default value
- CHECK:        Not supported on standard tables

JOIN PERFORMANCE:
- Filter early with WHERE so pruning eliminates micro-partitions
- Cluster large tables on common join/filter columns
- Avoid exploding joins (check join keys for duplicates)
- Use QUALIFY instead of self-joins for "latest record" logic
- Consider denormalization for read-heavy workloads

FACT vs DIMENSION TABLES:
- Fact Table:      Quantitative data (measures) and foreign keys
- Dimension Table: Descriptive attributes

SLOWLY CHANGING DIMENSIONS (SCD):
- Type 0: Fixed, never changes
- Type 1: Overwrite old data
- Type 2: Add new row, preserve history
- Type 3: Add new column for previous value
- Type 4: Separate history table
- Type 6: Hybrid (1+2+3)

SNOWFLAKE ARCHITECTURE:
- Storage layer:        Centralized, columnar, in cloud object storage
- Compute layer:        Independent virtual warehouses (scale up / scale out)
- Cloud services layer: Metadata, optimizer, security, transactions
- Time Travel:          Query/restore historical data (1 day default, up to 90 days)
- Fail-safe:            7-day Snowflake-managed recovery after Time Travel (permanent tables)
================================================================================
END OF SNOWFLAKE SQL INTERVIEW GUIDE
================================================================================
*/
