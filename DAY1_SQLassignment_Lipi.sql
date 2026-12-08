-- Q1
--Part A — Keys & Relationships 
-- Q1
SELECT
    conrelid::regclass AS table_name,
    conname AS constraint_name,
    conkey AS column_ids,
    array_length(conkey, 1) AS number_of_columns
FROM pg_constraint
WHERE contype = 'p'
  AND array_length(conkey, 1) > 1
ORDER BY table_name;
  
--Q2 PROBLEM
-- Q2
SELECT
    conrelid::regclass AS table_name,
    conname AS foreign_key_name,
    confrelid::regclass AS referenced_table
FROM pg_constraint
WHERE contype = 'f'
  AND confrelid = 'products'::regclass;
--Q3
---1. customers → orders
-- One-to-Many relationship:
-- One customer can have many orders,
-- but each order belongs to one customer.

---2. orders ↔ products
-- Many-to-Many relationship:
-- One order can contain many products,
-- and one product can appear in many orders.
-- The order_details table connects orders and products.

---3. employees → employee
-- Self-referencing One-to-Many relationship:
-- One employee (manager) can supervise many employees,
-- while each employee can report to another employee.

--Part B — Filtering, Sorting, NULLs
--Q4

SELECT DISTINCT city
FROM customers
WHERE country = 'Germany'
ORDER BY city ASC;

-- Q5
SELECT
    product_id,
    product_name,
    unit_price
FROM products
WHERE discontinued = 0
ORDER BY unit_price DESC
LIMIT 5;


-- Q6
SELECT
    product_name,
    unit_price
FROM products
WHERE unit_price BETWEEN 15 AND 25
  AND product_name ILIKE '%ch%'
ORDER BY product_name ASC;


-- Q7
SELECT
    customer_id,
    company_name,
    contact_name,
    COALESCE(fax, 'No Fax') AS fax
FROM customers
WHERE fax IS NULL
ORDER BY company_name;

--Part C — CASE, Strings, Dates
--Q8
SELECT
    product_id,
    product_name,
    units_in_stock,
    reorder_level,
    CASE
        WHEN units_in_stock = 0 THEN 'Out of stock'
        WHEN units_in_stock <= reorder_level THEN 'Reorder'
        ELSE 'OK'
    END AS stock_status
FROM products
ORDER BY product_id;

--Q9

SELECT
    first_name || ' ' || UPPER(last_name) AS employee_name,
    EXTRACT(
        YEAR FROM AGE(
            DATE '1998-12-31',
            hire_date
        )
    ) AS years_of_service
FROM employees
ORDER BY years_of_service DESC, employee_name ASC;

--Q10
SELECT
    TO_CHAR(DATE_TRUNC('month', order_date), 'Mon YYYY') AS month,
    COUNT(*) AS total_orders
FROM orders
WHERE order_date >= DATE '1997-01-01'
  AND order_date < DATE '1998-01-01'
GROUP BY DATE_TRUNC('month', order_date)
ORDER BY DATE_TRUNC('month', order_date);

--Q11
SELECT
    ship_via,
    ROUND(AVG(shipped_date - order_date), 1) AS avg_days_to_ship
FROM orders
WHERE shipped_date IS NOT NULL
GROUP BY ship_via
ORDER BY ship_via;

--Part D — Aggregates, GROUP BY, HAVING
--Q12
SELECT
    country,
    COUNT(*) AS total_customers
FROM customers
GROUP BY country
HAVING COUNT(*) > 5
ORDER BY total_customers DESC;

--Q13
SELECT
    ship_country,
    ROUND(SUM(freight)::numeric, 2) AS total_freight
FROM orders
WHERE order_date >= DATE '1998-01-01'
  AND order_date < DATE '1999-01-01'
GROUP BY ship_country
HAVING SUM(freight) > 1000
ORDER BY total_freight DESC;

--Q14
SELECT
    order_id,
    order_date,
    required_date,
    shipped_date,
    shipped_date - required_date AS days_late
FROM orders
WHERE shipped_date > required_date
ORDER BY days_late DESC;

--Q15
SELECT
    category_id,
    COUNT(*) AS product_count,
    ROUND(AVG(unit_price)::numeric, 2) AS average_price
FROM products
GROUP BY category_id
HAVING AVG(unit_price) > 25
ORDER BY average_price DESC;

--Part E — Execution Order (think, then fix)
--Q16
--The problem is this condition:WHERE n > 20. The alias n for (COUNT(*) AS n). 
--The WHERE clause is evaluated before grouping and aggregation take place. 
--Therefore, the alias n does not exist when WHERE is evaluated.
--The corrected code:
SELECT
    ship_country,
    COUNT(*) AS n
FROM orders
GROUP BY ship_country
HAVING COUNT(*) > 20
ORDER BY n DESC;

--Bonus
--Q17
SELECT DISTINCT ON (p.category_id)
       p.category_id,
       c.category_name,
       p.product_id,
       p.product_name,
       p.unit_price
FROM products p
JOIN categories c
    ON p.category_id = c.category_id
ORDER BY
    p.category_id,
    p.unit_price DESC,
    p.product_id ASC;

