-- Run with psql from the repository root, after scripts/get_data.sh.
\copy raw_listings (category, name, mrp_paise, discount_percent, available_quantity, selling_price_paise, weight_in_gms, out_of_stock, quantity) FROM 'data/zepto_v2.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
