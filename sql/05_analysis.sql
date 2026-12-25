-- Analysis added in this project. None of these queries is in the original.

-- @result duplicate_categories
-- A1. Which categories contain exactly the same products?
SELECT category_group, COUNT(*) AS categories, MAX(products) AS products_in_each
FROM category_groups
GROUP BY category_group
HAVING COUNT(*) > 1
ORDER BY products_in_each DESC;

-- @result double_counting
-- A2. How much does counting listings instead of products inflate the totals?
SELECT 'Raw listings' AS counted_by,
       COUNT(*)       AS row_count,
       ROUND(SUM(selling_price_paise / 100.0 * available_quantity), 2) AS stock_value
FROM raw_listings
UNION ALL
SELECT 'Distinct products', COUNT(*), SUM(selling_price * available_quantity)
FROM products
ORDER BY row_count DESC;

-- @result weight_placeholders
-- A3. Evidence that piece-counted items carry a made-up 58 g per piece.
SELECT quantity                    AS pieces,
       weight_in_gms,
       weight_in_gms / quantity    AS grams_per_piece,
       COUNT(DISTINCT TRIM(name))  AS product_names,
       MIN(TRIM(name))             AS example_1,
       MAX(TRIM(name))             AS example_2
FROM raw_listings
WHERE quantity > 0
  AND weight_in_gms = 58 * quantity
GROUP BY quantity, weight_in_gms
ORDER BY pieces;

-- @result available_quantity_distribution
-- A4. How is available quantity distributed? It never exceeds 6.
SELECT available_quantity,
       COUNT(*) AS products,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_products
FROM products
GROUP BY available_quantity
ORDER BY available_quantity;

-- @result discount_check
-- A5. Does the advertised discount match the two prices?
WITH actual AS (
    SELECT discount_percent,
           100 * (mrp - selling_price) / mrp AS actual_percent
    FROM products
)
SELECT COUNT(*)                                                     AS products,
       COUNT(*) FILTER (WHERE discount_percent = FLOOR(actual_percent)) AS advertised_is_rounded_down,
       COUNT(*) FILTER (WHERE discount_percent > actual_percent)    AS advertised_overstated,
       COUNT(*) FILTER (WHERE discount_percent = 0)                 AS no_discount_advertised
FROM actual;

-- @result stockout_by_group
-- A6. Which categories run out most?
SELECT category_group,
       COUNT(*)                                             AS products,
       COUNT(*) FILTER (WHERE out_of_stock)                 AS out_of_stock,
       ROUND(100.0 * AVG(out_of_stock::INT), 1)             AS stockout_pct
FROM products
JOIN product_groups USING (product_id)
GROUP BY category_group
ORDER BY stockout_pct DESC;

-- @result stockout_by_price
-- A7. Do cheap products run out more often?
WITH banded AS (
    SELECT out_of_stock,
           CASE WHEN mrp < 50  THEN 1 WHEN mrp < 100 THEN 2
                WHEN mrp < 200 THEN 3 WHEN mrp < 500 THEN 4 ELSE 5 END AS band
    FROM products
)
SELECT (ARRAY['Under 50', '50 to 99', '100 to 199', '200 to 499', '500 and over'])[band] AS mrp_band_rs,
       COUNT(*)                                 AS products,
       COUNT(*) FILTER (WHERE out_of_stock)     AS out_of_stock,
       ROUND(100.0 * AVG(out_of_stock::INT), 1) AS stockout_pct
FROM banded
GROUP BY band
ORDER BY band;

-- @result stockout_by_price_within_group
-- A8. Is A7 only a category effect? Compare cheap and dear inside each category.
SELECT category_group,
       COUNT(*) FILTER (WHERE mrp < 100)  AS products_under_100,
       ROUND(100.0 * AVG(out_of_stock::INT) FILTER (WHERE mrp < 100), 1)  AS stockout_pct_under_100,
       COUNT(*) FILTER (WHERE mrp >= 100) AS products_100_up,
       ROUND(100.0 * AVG(out_of_stock::INT) FILTER (WHERE mrp >= 100), 1) AS stockout_pct_100_up
FROM products
JOIN product_groups USING (product_id)
GROUP BY category_group
ORDER BY category_group;

-- @result stockout_by_discount
-- A9. Do discounted products run out more often?
WITH banded AS (
    SELECT out_of_stock,
           CASE WHEN discount_percent = 0  THEN 1 WHEN discount_percent < 10 THEN 2
                WHEN discount_percent < 20 THEN 3 WHEN discount_percent < 30 THEN 4 ELSE 5 END AS band
    FROM products
)
SELECT (ARRAY['None', '1 to 9%', '10 to 19%', '20 to 29%', '30% and over'])[band] AS discount_band,
       COUNT(*)                                 AS products,
       COUNT(*) FILTER (WHERE out_of_stock)     AS out_of_stock,
       ROUND(100.0 * AVG(out_of_stock::INT), 1) AS stockout_pct
FROM banded
GROUP BY band
ORDER BY band;

-- @result pack_size_steps
-- A10. For products sold in several sizes, how does price per 100 g change from
-- each size to the next one up? Uses the cheapest offer at each size.
WITH sizes AS (
    SELECT name, weight_in_gms, MIN(100 * selling_price / weight_in_gms) AS per_100g
    FROM products
    WHERE weight_in_gms IS NOT NULL
    GROUP BY name, weight_in_gms
), steps AS (
    SELECT name,
           LAG(weight_in_gms) OVER by_size AS smaller_gms,
           weight_in_gms                   AS larger_gms,
           LAG(per_100g) OVER by_size      AS smaller_per_100g,
           per_100g                        AS larger_per_100g
    FROM sizes
    WINDOW by_size AS (PARTITION BY name ORDER BY weight_in_gms)
)
SELECT name, smaller_gms, larger_gms,
       ROUND(smaller_per_100g, 2) AS smaller_per_100g,
       ROUND(larger_per_100g, 2)  AS larger_per_100g,
       ROUND(100 * (larger_per_100g / smaller_per_100g - 1), 1) AS change_pct
FROM steps
WHERE smaller_gms IS NOT NULL
ORDER BY change_pct DESC, name;

-- @result pack_size_summary
-- A11. Summary of A10: how often is the bigger pack better value?
WITH sizes AS (
    SELECT name, weight_in_gms, MIN(100 * selling_price / weight_in_gms) AS per_100g
    FROM products
    WHERE weight_in_gms IS NOT NULL
    GROUP BY name, weight_in_gms
), steps AS (
    SELECT per_100g / LAG(per_100g) OVER (PARTITION BY name ORDER BY weight_in_gms) - 1 AS change
    FROM sizes
)
SELECT COUNT(*)                             AS size_steps,
       COUNT(*) FILTER (WHERE change < 0)   AS bigger_is_cheaper,
       COUNT(*) FILTER (WHERE change = 0)   AS same_price,
       COUNT(*) FILTER (WHERE change > 0)   AS bigger_is_dearer,
       ROUND((100 * PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY change))::NUMERIC, 1) AS median_change_pct
FROM steps
WHERE change IS NOT NULL;
