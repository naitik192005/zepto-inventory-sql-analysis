# Zepto inventory analysis in SQL

A PostgreSQL analysis of 3,732 product listings from Zepto, an Indian quick-commerce grocery app. It cleans the published dataset, answers eight business questions, and looks at what drives products out of stock.

**This project builds on [zepto-SQL-data-analysis-project](https://github.com/amlanmohanty1/zepto-SQL-data-analysis-project) by Amlan Mohanty.** The dataset choice, the eight questions and the starting SQL are his. The [section below](#what-is-original-and-what-was-added) lists what was added here.

## Findings

**1. More than half the rows are repeats, and they more than double the totals.** The 3,732 listings describe only 1,800 distinct products. Several categories hold exactly the same products: Cooking Essentials and Munchies share all 514, and Chocolates & Candies, Ice Cream & Desserts and Packaged Food share all 388. Adding up listings gives a stock value of Rs 22.4 lakh. Counting each product once gives Rs 10.6 lakh.

![Stock value from raw listings and from distinct products](charts/double_counting.png)

**2. Cheaper products are out of stock far more often.** 22.0% of products with an MRP under Rs 50 are out of stock, against 5.7% of those between Rs 200 and Rs 499. The pattern holds inside seven of the nine category groups, so it is not only a matter of which categories are cheap. The exceptions are Fruits & Vegetables and Meats, Fish & Eggs.

![Share of products out of stock by price band](charts/stockout_by_price.png)

**3. Biscuits run out most.** 28.6% of biscuit products are out of stock, against 12.1% of all products. Beverages and dairy follow at 21.7%.

![Share of products out of stock by category](charts/stockout_by_category.png)

**4. The bigger pack is usually better value, but not always.** Going up one pack size lowered the price per 100 g in 70 of 103 cases, by a median of 9.0% across all 103. In 30 cases the bigger pack cost more per 100 g. For example, Fortune Soyabean Oil costs Rs 18.10 per 100 g in the 1 kg pack and Rs 19.98 in the 5 kg pack.

**5. Advertised discounts are honest.** All 1,800 advertised percentages equal the real price cut, rounded down.

## Data problems that change the answers

| Problem | Effect | What this project does |
|---|---|---|
| The same product is listed under several categories | Category totals are counted two or three times | Keeps one row per product and a separate product-to-category table |
| Items sold by the piece have a placeholder weight of 58 g each, so a watermelon weighs 58 g and 20 sanitary pads weigh 1,160 g | Such items look like bargains per gram | Treats 158 missing or placeholder weights as unknown |
| `availableQuantity` never exceeds 6, and 43.5% of products sit at exactly 6 | It looks like a display or order limit, not a warehouse count | Calls the total "stock value" and treats it as a lower bound |
| One product has a price of zero | It distorts price figures | Drops it |

## What is original and what was added

| From Amlan Mohanty's project | Added or changed here |
|---|---|
| Choice of dataset | Raw table kept untouched, with a cleaned product table and category table beside it |
| Table design and exploration queries | Detection of duplicate categories and placeholder weights |
| Zero-price removal and paise-to-rupee conversion | Conversion that is safe to run more than once |
| Questions Q1 to Q8 and their first SQL | Rewritten Q1 to Q8, with each change noted above the query |
| | Eleven new queries on duplicates, stockouts, discounts and pack sizes |
| | One-command rebuild, saved results and charts |

His unmodified script and licence are in [`original/`](original/).

## Run it

You need PostgreSQL with a role that can create databases, and Python 3.

```bash
pip install -r requirements.txt
bash run.sh
```

This downloads the data, builds a database called `zepto`, and writes every result to `results/` and every chart to `charts/`.

| Path | Contents |
|---|---|
| `sql/01_schema.sql` to `sql/03_clean.sql` | Tables, loading and cleaning |
| `sql/04_original_questions.sql` | The eight original questions on clean data |
| `sql/05_analysis.sql` | The added analysis |
| `results/` | The output of each query as CSV |

## Limits

- The data is a single snapshot with no recorded collection date. It shows what was out of stock at that moment, not how often things run out.
- There are no sales figures, so nothing here measures revenue or demand.
- Finding 2 is a correlation. The data cannot say why cheap products are out of stock more often.
- A product can belong to more than one category group, so group figures do not add up to the overall total.
- Pack sizes were matched by exact product name, so sizes listed under slightly different names are missed. Some large price gaps may come from wrong weights in the source.

## Credits and licence

- Original project: [Amlan Mohanty](https://github.com/amlanmohanty1/zepto-SQL-data-analysis-project), MIT licence.
- Dataset: [Zepto Inventory Dataset](https://www.kaggle.com/datasets/palvinder2006/zepto-inventory-dataset) on Kaggle. The original project describes it as scraped from Zepto's product listings. It is not redistributed here.
- The code is under the [MIT licence](LICENSE). This project is not affiliated with Zepto.
