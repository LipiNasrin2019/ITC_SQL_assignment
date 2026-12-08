--## Part A — CTEs
--Q1 SQL PROBLEM
WITH customer_revenue AS (
    SELECT
        o.customer_id,
        SUM(
            od.unit_price::numeric
            * od.quantity
            * (1 - od.discount::numeric)
        ) AS total_revenue
    FROM orders o
    INNER JOIN order_details od
        ON o.order_id = od.order_id
    GROUP BY o.customer_id
),
average_revenue AS (
    SELECT
        AVG(total_revenue) AS avg_customer_revenue
    FROM customer_revenue
)
SELECT
    c.customer_id,
    c.company_name,
    ROUND(cr.total_revenue, 2) AS total_revenue
FROM customer_revenue cr
INNER JOIN customers c
    ON cr.customer_id = c.customer_id
CROSS JOIN average_revenue ar
WHERE cr.total_revenue > ar.avg_customer_revenue
ORDER BY cr.total_revenue DESC;

--Q2 PROBLEM
WITH RECURSIVE employee_hierarchy AS (

    -- Anchor query: Find Andrew Fuller's direct reports
    SELECT
        employee_id,
        first_name,
        last_name,
        reports_to,
        1 AS level
    FROM employees
    WHERE reports_to = 2

    UNION ALL

    -- Recursive query: Find employees reporting to the previous level
    SELECT
        e.employee_id,
        e.first_name,
        e.last_name,
        e.reports_to,
        eh.level + 1 AS level
    FROM employees e
    INNER JOIN employee_hierarchy eh
        ON e.reports_to = eh.employee_id
)

SELECT
    employee_id,
    first_name || ' ' || last_name AS employee_name,
    reports_to AS manager_id,
    level
FROM employee_hierarchy
ORDER BY level, employee_id;

--## Part B — Window Functions & Ranking
--Q3
WITH product_averages AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category_id,
        p.unit_price,
        AVG(p.unit_price) OVER (
            PARTITION BY p.category_id
        ) AS category_average
    FROM products p
)
SELECT
    product_id,
    product_name,
    unit_price,
    ROUND(category_average::numeric, 2) AS category_average,
    ROUND(
        (
            (unit_price - category_average)
            / NULLIF(category_average, 0) * 100
        )::numeric,
        2
    ) AS percentage_difference
FROM product_averages
ORDER BY category_id, product_name;

--Q4
WITH monthly_revenue AS (
    SELECT
        DATE_TRUNC('month', o.order_date) AS month_start,
        SUM(
            od.unit_price::numeric
            * od.quantity
            * (1 - od.discount::numeric)
        ) AS monthly_revenue
    FROM orders o
    INNER JOIN order_details od
        ON o.order_id = od.order_id
    WHERE o.order_date >= DATE '1997-01-01'
      AND o.order_date < DATE '1998-01-01'
    GROUP BY DATE_TRUNC('month', o.order_date)
)
SELECT
    TO_CHAR(month_start, 'Mon YYYY') AS month,
    ROUND(monthly_revenue, 2) AS monthly_revenue,
    ROUND(
        SUM(monthly_revenue) OVER (
            ORDER BY month_start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ),
        2
    ) AS running_total
FROM monthly_revenue
ORDER BY month_start;

--Q5
WITH employee_orders AS (
    SELECT
        e.employee_id,
        e.first_name || ' ' || e.last_name AS employee_name,
        COUNT(o.order_id) AS total_orders
    FROM employees e
    LEFT JOIN orders o
        ON e.employee_id = o.employee_id
    GROUP BY
        e.employee_id,
        e.first_name,
        e.last_name
)
SELECT
    employee_id,
    employee_name,
    total_orders,

    RANK() OVER (
        ORDER BY total_orders DESC
    ) AS employee_rank,

    DENSE_RANK() OVER (
        ORDER BY total_orders DESC
    ) AS dense_employee_rank

FROM employee_orders
ORDER BY total_orders DESC, employee_id;


--Q6
WITH product_sales AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category_id,
        c.category_name,
        SUM(od.quantity) AS total_quantity_sold
    FROM products p
    INNER JOIN categories c
        ON p.category_id = c.category_id
    INNER JOIN order_details od
        ON p.product_id = od.product_id
    GROUP BY
        p.product_id,
        p.product_name,
        p.category_id,
        c.category_name
),
ranked_products AS (
    SELECT
        *,
        DENSE_RANK() OVER (
            PARTITION BY category_id
            ORDER BY total_quantity_sold DESC
        ) AS sales_rank
    FROM product_sales
)
SELECT
    category_name,
    product_id,
    product_name,
    total_quantity_sold,
    sales_rank
FROM ranked_products
WHERE sales_rank <= 3
ORDER BY
    category_name,
    sales_rank,
    product_name;

--## Part C — LEAD / LAG
--Q7
WITH customer_order_gaps AS (
    SELECT
        o.customer_id,
        c.company_name,
        o.order_id,
        o.order_date,

        LAG(o.order_date) OVER (
            PARTITION BY o.customer_id
            ORDER BY o.order_date, o.order_id
        ) AS previous_order_date

    FROM orders o
    INNER JOIN customers c
        ON o.customer_id = c.customer_id
)
SELECT
    customer_id,
    company_name,
    order_id,
    previous_order_date,
    order_date,
    order_date - previous_order_date AS days_since_previous_order
FROM customer_order_gaps
WHERE previous_order_date IS NOT NULL
  AND order_date - previous_order_date > 90
ORDER BY days_since_previous_order DESC;

--Q8
WITH quarterly_revenue AS (
    SELECT
        DATE_TRUNC('quarter', o.order_date) AS quarter_start,
        SUM(
            od.unit_price::numeric
            * od.quantity
            * (1 - od.discount::numeric)
        ) AS revenue
    FROM orders o
    INNER JOIN order_details od
        ON o.order_id = od.order_id
    GROUP BY DATE_TRUNC('quarter', o.order_date)
),
quarter_comparison AS (
    SELECT
        quarter_start,
        revenue,
        LAG(revenue) OVER (
            ORDER BY quarter_start
        ) AS previous_quarter_revenue
    FROM quarterly_revenue
)
SELECT
    TO_CHAR(quarter_start, 'YYYY-"Q"Q') AS quarter,
    ROUND(revenue, 2) AS revenue,
    ROUND(previous_quarter_revenue, 2) AS previous_quarter_revenue,
    ROUND(revenue - previous_quarter_revenue, 2) AS revenue_change
FROM quarter_comparison
ORDER BY quarter_start;

--## Part D — PIVOT / UNPIVOT
--Q9
SELECT
    ship_country,

    COUNT(*) FILTER (
        WHERE order_date >= DATE '1996-01-01'
          AND order_date < DATE '1997-01-01'
    ) AS "1996",

    COUNT(*) FILTER (
        WHERE order_date >= DATE '1997-01-01'
          AND order_date < DATE '1998-01-01'
    ) AS "1997",

    COUNT(*) FILTER (
        WHERE order_date >= DATE '1998-01-01'
          AND order_date < DATE '1999-01-01'
    ) AS "1998"

FROM orders
WHERE ship_country IN (
    'USA',
    'Germany',
    'Brazil',
    'France',
    'UK'
)
AND order_date >= DATE '1996-01-01'
AND order_date < DATE '1999-01-01'
GROUP BY ship_country
ORDER BY ship_country;

--Q10
SELECT
    e.employee_id,
    v.attribute,
    v.value
FROM employees e
CROSS JOIN LATERAL (
    VALUES
        ('home_phone', e.home_phone),
        ('extension',  e.extension),
        ('city',       e.city)
) AS v(attribute, value)
ORDER BY
    e.employee_id,
    v.attribute;

--## Part E — Views, Materialized Views, Temp Tables
---Q11
CREATE SCHEMA IF NOT EXISTS training;
-------
CREATE OR REPLACE VIEW training.v_product_sales AS
SELECT
    p.product_name,
    c.category_name,
    SUM(od.quantity) AS units_sold,
    SUM(
        od.unit_price::numeric
        * od.quantity
        * (1 - od.discount::numeric)
    ) AS revenue
FROM products p
INNER JOIN categories c
    ON p.category_id = c.category_id
INNER JOIN order_details od
    ON p.product_id = od.product_id
GROUP BY
    p.product_id,
    p.product_name,
    c.category_name;
-----
SELECT
    product_name,
    category_name,
    units_sold,
    ROUND(revenue, 2) AS revenue
FROM training.v_product_sales
ORDER BY revenue DESC
LIMIT 10;
----------
SELECT *
FROM training.v_product_sales;

--Q12
CREATE MATERIALIZED VIEW training.mv_country_year AS
SELECT
    o.ship_country,
    EXTRACT(YEAR FROM o.order_date)::integer AS year,
    SUM(
        od.unit_price::numeric
        * od.quantity
        * (1 - od.discount::numeric)
    ) AS revenue
FROM orders o
INNER JOIN order_details od
    ON o.order_id = od.order_id
GROUP BY
    o.ship_country,
    EXTRACT(YEAR FROM o.order_date);
----
CREATE UNIQUE INDEX idx_mv_country_year
ON training.mv_country_year (ship_country, year);
----
REFRESH MATERIALIZED VIEW CONCURRENTLY
training.mv_country_year;

---
SELECT
    ship_country,
    year,
    ROUND(revenue, 2) AS revenue
FROM training.mv_country_year
ORDER BY ship_country, year;

---Q13
CREATE TEMP TABLE temp_discontinued_products AS
SELECT
    p.product_id,
    p.product_name,
    p.unit_price,
    MAX(o.order_date) AS last_order_date
FROM products p
LEFT JOIN order_details od
    ON p.product_id = od.product_id
LEFT JOIN orders o
    ON od.order_id = o.order_id
WHERE p.discontinued = 1
GROUP BY
    p.product_id,
    p.product_name,
    p.unit_price;
	
-----
SELECT *
FROM temp_discontinued_products
ORDER BY last_order_date DESC NULLS LAST;
----
SELECT *
FROM temp_discontinued_products;
---
SELECT COUNT(*)
FROM temp_discontinued_products;

--## Part F — Functions & Procedures
--Q14
CREATE OR REPLACE FUNCTION training.fn_employee_sales(
    p_emp INT,
    p_year INT
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_total_sales NUMERIC;
BEGIN
    SELECT
        COALESCE(
            SUM(
                od.unit_price::numeric
                * od.quantity
                * (1 - od.discount::numeric)
            ),
            0
        )
    INTO v_total_sales
    FROM orders o
    INNER JOIN order_details od
        ON o.order_id = od.order_id
    WHERE o.employee_id = p_emp
      AND EXTRACT(YEAR FROM o.order_date) = p_year;

    RETURN v_total_sales;
END;
$$;
--Test the function for one employee
SELECT training.fn_employee_sales(2, 1997);

--List 1997 sales for every employee
SELECT
    e.employee_id,
    e.first_name || ' ' || e.last_name AS employee_name,
    ROUND(
        training.fn_employee_sales(e.employee_id, 1997),
        2
    ) AS sales_1997
FROM employees e
ORDER BY sales_1997 DESC;

--Try different employees and years
-- Employee 2, year 1996
SELECT training.fn_employee_sales(2, 1996);

-- Employee 2, year 1998
SELECT training.fn_employee_sales(2, 1998);

--Q15
--Create the audit table
CREATE SCHEMA IF NOT EXISTS training;

CREATE TABLE IF NOT EXISTS training.stock_audit (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id SMALLINT NOT NULL REFERENCES products(product_id),
    qty_added INTEGER NOT NULL,
    stock_before INTEGER NOT NULL,
    stock_after INTEGER NOT NULL,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

---Create the stored procedure
CREATE OR REPLACE PROCEDURE training.sp_restock(
    p_product INT,
    p_qty INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_stock_before INTEGER;
    v_stock_after INTEGER;
BEGIN
    -- Validation 1: Quantity must be positive
    IF p_qty IS NULL OR p_qty <= 0 THEN
        RAISE EXCEPTION
            'Restock quantity must be greater than zero';
    END IF;

    -- Find product and lock its row
    SELECT COALESCE(units_in_stock, 0)
    INTO v_stock_before
    FROM products
    WHERE product_id = p_product
    FOR UPDATE;

    -- Validation 2: Product must exist
    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Product ID % does not exist', p_product;
    END IF;

    -- Update product stock
    UPDATE products
    SET units_in_stock = v_stock_before + p_qty
    WHERE product_id = p_product
    RETURNING units_in_stock
    INTO v_stock_after;

    -- Insert audit record
    INSERT INTO training.stock_audit (
        product_id,
        qty_added,
        stock_before,
        stock_after
    )
    VALUES (
        p_product,
        p_qty,
        v_stock_before,
        v_stock_after
    );

    RAISE NOTICE
        'Product % restocked: % -> %',
        p_product,
        v_stock_before,
        v_stock_after;
END;
$$;

---
-- Start transaction
BEGIN;

-- Check stock before restocking
SELECT
    product_id,
    product_name,
    units_in_stock
FROM products
WHERE product_id = 1;

-- Execute procedure
CALL training.sp_restock(1, 10);

-- Check updated stock
SELECT
    product_id,
    product_name,
    units_in_stock
FROM products
WHERE product_id = 1;

-- Check audit record
SELECT *
FROM training.stock_audit
WHERE product_id = 1
ORDER BY audit_id DESC;

-- Undo all changes
ROLLBACK;

---
SELECT
    product_id,
    product_name,
    units_in_stock
FROM products
WHERE product_id = 1;

--
CALL training.sp_restock(1, 0);
--
CALL training.sp_restock(99999, 10);

---Q16
--CREATE SCHEMA IF NOT EXISTS training;
DROP TABLE IF EXISTS training.od_copy;

CREATE TABLE training.od_copy AS
SELECT *
FROM order_details
WHERE order_id < 10260;

---
SELECT COUNT(*) AS initial_count
FROM training.od_copy;

---
INSERT INTO training.od_copy
SELECT *
FROM order_details
WHERE order_id < 10255;

--
SELECT
    order_id,
    product_id,
    COUNT(*) AS duplicate_count
FROM training.od_copy
GROUP BY
    order_id,
    product_id
HAVING COUNT(*) > 1
ORDER BY order_id, product_id;

---
WITH ranked_duplicates AS (
    SELECT
        ctid,
        ROW_NUMBER() OVER (
            PARTITION BY order_id, product_id
            ORDER BY ctid
        ) AS row_num
    FROM training.od_copy
)
DELETE FROM training.od_copy od
USING ranked_duplicates rd
WHERE od.ctid = rd.ctid
  AND rd.row_num > 1;

---
SELECT COUNT(*) AS final_count
FROM training.od_copy;

----
SELECT
    order_id,
    product_id,
    COUNT(*) AS duplicate_count
FROM training.od_copy
GROUP BY order_id, product_id
HAVING COUNT(*) > 1;
