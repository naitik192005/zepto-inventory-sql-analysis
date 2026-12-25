-- Build the clean tables from raw_listings. raw_listings is never modified, so
-- this file can be re-run safely: paise are converted to rupees exactly once.

BEGIN;

CREATE OR REPLACE FUNCTION clean_weight(weight INTEGER, quantity INTEGER)
RETURNS INTEGER LANGUAGE sql IMMUTABLE AS $$
    SELECT CASE
        WHEN weight = 0 THEN NULL
        WHEN weight % 58 = 0 AND weight <> quantity THEN NULL
        ELSE weight
    END
$$;

TRUNCATE product_categories, products RESTART IDENTITY;

-- One row per distinct product. The same product is often listed under several
-- categories with every other column identical; those rows collapse to one.
-- The one listing with a zero price is dropped.
--
-- Weights become NULL when they cannot be real:
--   * zero, or
--   * a multiple of 58 g that disagrees with the pack quantity. Items sold by
--     the piece carry 58 g per piece whatever they are: a watermelon is 58 g,
--     a 20-pack of sanitary pads is 1160 g. See the weight_placeholders query
--     in 05_analysis.sql.
INSERT INTO products (name, mrp, discount_percent, selling_price,
                      available_quantity, weight_in_gms, out_of_stock, quantity)
SELECT DISTINCT
       TRIM(name),
       mrp_paise / 100.0,
       discount_percent,
       selling_price_paise / 100.0,
       available_quantity,
       clean_weight(weight_in_gms, quantity),
       out_of_stock,
       quantity
FROM raw_listings
WHERE mrp_paise > 0
ORDER BY 1, 2, 3, 4, 5, 6, 7, 8;

INSERT INTO product_categories (product_id, category)
SELECT DISTINCT p.product_id, r.category
FROM raw_listings r
JOIN products p
  ON  p.name               = TRIM(r.name)
  AND p.mrp                = r.mrp_paise / 100.0
  AND p.discount_percent   = r.discount_percent
  AND p.selling_price      = r.selling_price_paise / 100.0
  AND p.available_quantity = r.available_quantity
  AND p.weight_in_gms IS NOT DISTINCT FROM clean_weight(r.weight_in_gms, r.quantity)
  AND p.out_of_stock       = r.out_of_stock
  AND p.quantity           = r.quantity;

-- Several categories hold exactly the same set of products. Give each such set
-- one label so that it is counted once in category comparisons.
DROP VIEW IF EXISTS product_groups, category_groups;
CREATE VIEW category_groups AS
WITH fingerprint AS (
    SELECT category, ARRAY_AGG(product_id ORDER BY product_id) AS product_ids
    FROM product_categories
    GROUP BY category
)
SELECT category,
       STRING_AGG(category, ' = ') OVER (
           PARTITION BY product_ids ORDER BY category
           ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
       ) AS category_group,
       CARDINALITY(product_ids) AS products
FROM fingerprint;

-- One row per product per distinct category set. A product can still belong to
-- more than one group, so group figures must not be added up to a grand total.
CREATE VIEW product_groups AS
SELECT DISTINCT pc.product_id, cg.category_group
FROM product_categories pc
JOIN category_groups cg USING (category);

COMMIT;
