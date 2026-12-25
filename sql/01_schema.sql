-- Tables for the Zepto listing snapshot.
-- raw_listings       the CSV exactly as published (prices in paise)
-- products           one row per distinct product, prices in rupees
-- product_categories which category pages each product is listed under

DROP TABLE IF EXISTS product_categories, products, raw_listings CASCADE;

CREATE TABLE raw_listings (
    listing_id               INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category                 TEXT    NOT NULL,
    name                     TEXT    NOT NULL,
    mrp_paise                INTEGER NOT NULL,
    discount_percent         INTEGER NOT NULL,
    available_quantity       INTEGER NOT NULL,
    selling_price_paise      INTEGER NOT NULL,
    weight_in_gms            INTEGER NOT NULL,
    out_of_stock             BOOLEAN NOT NULL,
    quantity                 INTEGER NOT NULL
);

CREATE TABLE products (
    product_id         INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name               TEXT          NOT NULL,
    mrp                NUMERIC(8,2)  NOT NULL CHECK (mrp > 0),
    discount_percent   INTEGER       NOT NULL CHECK (discount_percent BETWEEN 0 AND 100),
    selling_price      NUMERIC(8,2)  NOT NULL CHECK (selling_price BETWEEN 0 AND mrp),
    available_quantity INTEGER       NOT NULL CHECK (available_quantity >= 0),
    weight_in_gms      INTEGER       CHECK (weight_in_gms > 0),  -- NULL = missing or placeholder
    out_of_stock       BOOLEAN       NOT NULL,
    quantity           INTEGER       NOT NULL
);

CREATE TABLE product_categories (
    product_id INTEGER NOT NULL REFERENCES products,
    category   TEXT    NOT NULL,
    PRIMARY KEY (product_id, category)
);
