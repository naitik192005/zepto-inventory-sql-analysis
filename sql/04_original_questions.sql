-- The eight business questions from Amlan Mohanty's project, answered on the
-- cleaned tables. Questions are his; "Changed" notes say what differs here.
-- His script is in original/Zepto_SQL_data_analysis.sql.

-- @result q1_top_discounts
-- Q1. Which products have the biggest discounts?
-- Changed: ties at the cut-off are kept instead of dropped arbitrarily.
SELECT name, mrp, selling_price, discount_percent
FROM products
ORDER BY discount_percent DESC
FETCH FIRST 10 ROWS WITH TIES;

-- @result q2_expensive_out_of_stock
-- Q2. Which products with an MRP above Rs 300 are out of stock?
SELECT name, mrp, selling_price
FROM products
WHERE out_of_stock AND mrp > 300
ORDER BY mrp DESC, name;

-- @result q3_stock_value_by_group
-- Q3. How much is the visible stock worth in each category?
-- Changed: called stock value, not revenue (nothing here records a sale), and
-- categories with identical contents are reported once.
SELECT category_group,
       COUNT(*)                                 AS products,
       SUM(selling_price * available_quantity)  AS stock_value
FROM products
JOIN product_groups USING (product_id)
GROUP BY category_group
ORDER BY stock_value DESC;

-- @result q4_expensive_low_discount
-- Q4. Which products have an MRP above Rs 500 and a discount below 10%?
SELECT name, mrp, discount_percent
FROM products
WHERE mrp > 500 AND discount_percent < 10
ORDER BY mrp DESC, discount_percent DESC, name;

-- @result q5_average_discount_by_group
-- Q5. Which categories have the highest average discount?
-- Changed: identical categories no longer take several of the top places.
SELECT category_group,
       ROUND(AVG(discount_percent), 2) AS avg_discount,
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY discount_percent) AS median_discount
FROM products
JOIN product_groups USING (product_id)
GROUP BY category_group
ORDER BY avg_discount DESC;

-- @result q6_price_per_100g
-- Q6. What is the price per 100 g for products above 100 g?
-- Changed: priced per 100 g so that rounding does not create ties, strictly
-- above 100 g, and placeholder weights are excluded.
SELECT name, weight_in_gms, selling_price,
       ROUND(100 * selling_price / weight_in_gms, 2) AS price_per_100g
FROM products
WHERE weight_in_gms > 100
ORDER BY price_per_100g, name;

-- @result q7_weight_bands
-- Q7. How do products split into weight bands?
-- Changed: counts per band, and unknown weights get their own band.
SELECT CASE
           WHEN weight_in_gms IS NULL  THEN 'Unknown'
           WHEN weight_in_gms < 1000   THEN 'Low (under 1 kg)'
           WHEN weight_in_gms < 5000   THEN 'Medium (1 to under 5 kg)'
           ELSE 'Bulk (5 kg and over)'
       END AS weight_band,
       COUNT(*) AS products
FROM products
GROUP BY weight_band
ORDER BY products DESC;

-- @result q8_stock_weight_by_group
-- Q8. What does the visible stock weigh in each category?
-- Changed: in kg, identical categories once, and products without a usable
-- weight are counted beside the total instead of distorting it.
SELECT category_group,
       ROUND(SUM(weight_in_gms * available_quantity) / 1000.0, 1) AS stock_weight_kg,
       COUNT(*) FILTER (WHERE weight_in_gms IS NULL)              AS products_without_weight
FROM products
JOIN product_groups USING (product_id)
GROUP BY category_group
ORDER BY stock_weight_kg DESC;
