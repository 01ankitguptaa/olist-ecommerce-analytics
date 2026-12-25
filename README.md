# Olist e-commerce sales and delivery analysis

**Ankit Gupta** · Power BI · MySQL 8 · Excel · Python · Power Query · DAX

I analysed **99,441 orders** to find which categories led sales and where deliveries slowed down. Health & Beauty, Watches & Gifts and Bed, Bath & Table together generated about **25.9% of delivered merchandise sales**. For orders placed in March, the late delivery rate climbed from **4.56% in 2017 to 18.96% in 2018**.

[Dashboard PDF](06_Power_BI/Olist_Ecommerce_Sales_Dashboard.pdf) · [Interactive Power BI file](06_Power_BI/Ecommerce_Sales_Dashboard.pbix) · [Business insights](08_Documentation/Olist_Business_Insights.pdf) · [Python notebook](03_Python/Olist_Delivery_Analysis.ipynb)

![Power BI dashboard with all years and states selected. Delivered item sales total 13.22M and the delivery rate is 97.02%.](07_Dashboard_Screenshots/PowerBI_Sales_Overview.png)

## Sales patterns

| Finding | What I would check next |
| --- | --- |
| Health & Beauty led with 1.23M, followed by Watches & Gifts at 1.17M and Bed, Bath & Table at 1.02M. Together they contributed about 3.42M of the 13.22M total. | Compare unit volumes and item prices within each category before changing inventory targets. |
| São Paulo state recorded 5.07M in sales against 1.76M in Rio de Janeiro state. The average delivered order was worth 142.48 in Rio and 125.12 in São Paulo. | Compare the number of items per order within the same categories to see what explains the 17.36 difference. |
| November was the strongest sales month in the [2017 dashboard](07_Dashboard_Screenshots/PowerBI_Sales_2017.png). | Compare October, November and December by category before treating the peak as seasonal. |
| Credit cards accounted for 78.5% of the amount paid on delivered orders. | Check card payments first when reconciling receipts, allowing for orders paid with more than one method. |

## Why March 2018 deserves a closer look

Among deliveries with both an arrival date and an estimate, **1,328 of 7,003** March 2018 orders arrived late. In March 2017, the corresponding count was **116 of 2,546**. The chart groups orders by purchase month and compares the eight months with delivery outcomes in both years.

![Late delivery rates by purchase month from January through August. The March rates were 18.96% in 2018 and 4.56% in 2017.](07_Dashboard_Screenshots/Python_Late_Delivery_Trend.png)

I split the journey at the carrier handoff. One March 2017 order lacked a valid handoff sequence, leaving 2,545 orders for that month and 7,003 for March 2018.

| Average time in days | March 2017 | March 2018 | Change |
| --- | ---: | ---: | ---: |
| Purchase to carrier handoff | 3.12 | 3.33 | +0.22 |
| Carrier handoff to arrival | 9.84 | 12.97 | +3.13 |
| Purchase to promised date | 25.37 | 22.67 | −2.71 |

The largest increase came **after handoff**, while customers were also given shorter delivery estimates. I would first compare transit times on routes with high order volumes in both months. A change in the mix of sellers, products or destinations could account for some of the difference.

The first two rows measure elapsed time. The promise window uses calendar dates. I calculated changes before rounding.

## Checks across the four tools

**Power BI and MySQL.** The [SQL validation query](04_SQL/PowerBI_KPI_Validation.sql) matched all seven values in the unfiltered dashboard at the displayed precision. The 2017 column shows a separate filter selection with all states included.

| Measure | All years | 2017 | Calculation |
| --- | ---: | ---: | --- |
| Delivery rate | 97.02% | 96.29% | Delivered orders divided by all orders |
| Sales | 13.22M | 5.96M | Sum of item prices on delivered orders |
| Orders | 99K | 45K | Distinct order IDs across all statuses |
| Customers | 96K | 44K | Distinct values of `customer_unique_id` |
| Average order value | 137.04 | 137.31 | Delivered item sales divided by delivered orders |
| Freight | 2.20M | 958.63K | Sum of freight charges on delivered items |
| Payments | 15.42M | 6.92M | Sum of payments on delivered orders |

Amounts use the source currency. K means thousand and M means million. Shares based on rounded category amounts are approximate. I aggregated items and payments separately because joining two item rows to two payment rows would produce four rows for one order.

<details>
<summary>View the seven MySQL results</summary>

![MySQL returned Match for each of the seven dashboard measures.](07_Dashboard_Screenshots/SQL_KPI_Validation.png)

</details>

**Excel and Python.** The [workbook](02_Excel_Analysis/Ecommerce_Excel_Analysis.xlsx) and the [notebook](03_Python/Olist_Delivery_Analysis.ipynb) use the same order records. Python recalculates six measures from the original fields.

- Of 99,441 orders, 96,478 were delivered (**97.02%**). Eight delivered orders have no recorded arrival date.
- Among the 96,470 deliveries with dates, 89,936 arrived on time (**93.23%**) and 6,534 arrived late (**6.77%**). An arrival on the promised date counts as on time.
- Delivery took **12.09 days** on average, using completed 24-hour periods per order. Six cancelled orders with arrival dates are excluded. Late orders missed the promised date by **10.62 calendar days** on average.
- Of the 6,534 late deliveries, **2,862 (43.8%)** arrived more than a week after the promised date. I would track this group separately to see whether a change in delivery estimates reduces long delays.

## Reproduce the analysis

1. **Dashboard.** Download the [Power BI report](06_Power_BI/Ecommerce_Sales_Dashboard.pbix) and open **Sales Overview** in Power BI Desktop. Set **Order Year** and **Customer State** to **All**. Select 2017 to check the second view. The [PDF](06_Power_BI/Olist_Ecommerce_Sales_Dashboard.pdf) shows a static preview.
2. **Excel and Python.** Keep the original folder names when downloading the workbook and notebook. The notebook reads the saved `olist_orders_dataset` worksheet. To refresh Excel, point its Power Query source to your local `olist_orders_dataset.csv`. The notebook can also read `01_Raw_Data/olist_orders_dataset.csv` if the workbook is absent.
3. **MySQL.** Use the [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce). Load the six CSVs into the `ecommerce` schema using the table names below. Run the [validation query](04_SQL/PowerBI_KPI_Validation.sql) to compare MySQL results with the unfiltered dashboard. The [analysis script](04_SQL/Ecommerce_SQL_Analysis.sql) contains 25 numbered queries. Query 03 checks delivery time, query 16 compares states and query 22 ranks categories. The original import examples at the end are commented out to prevent accidental reloading.

<details>
<summary>Python commands and MySQL source mapping</summary>

From the repository root, run the following commands in a terminal, then run the notebook cells in order. On Windows, use `py` in place of `python` if needed.

```sh
python -m pip install notebook pandas matplotlib openpyxl
python -m notebook 03_Python/Olist_Delivery_Analysis.ipynb
```

| Source CSV | MySQL table |
| --- | --- |
| `olist_orders_dataset.csv` | `orders` |
| `olist_customers_dataset.csv` | `customers` |
| `olist_order_items_dataset.csv` | `order_items` |
| `olist_order_payments_dataset.csv` | `payments` |
| `olist_products_dataset.csv` | `products` |
| `product_category_name_translation.csv` | `category_translation` |

Keep order and customer identifiers as text. Import blank delivery timestamps as SQL `NULL`. Use `customer_id` to join orders and customers, and `customer_unique_id` to count individuals across orders.

</details>
