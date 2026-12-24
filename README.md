# Olist e-commerce sales analysis

**Ankit Gupta** · MySQL 8 · Power BI · Power Query · DAX

Which product categories account for the most sales, and how does the value of a delivered order vary by state? I used Olist order, item, customer and payment data to answer these questions and checked the dashboard totals independently in MySQL.

**The three largest categories generated about 3.42M, or 25.9% of delivered merchandise sales.** Health & Beauty led at 1.23M, followed by Watches & Gifts at 1.17M and Bed, Bath & Table at 1.02M.

[Business insights and KPI definitions](08_Documentation/Olist_Business_Insights.pdf) · [2017 dashboard](07_Dashboard_Screenshots/PowerBI_Sales_2017.png) · [MySQL results](07_Dashboard_Screenshots/SQL_KPI_Validation.png)

![Olist dashboard with both filters set to All, showing six KPIs, monthly sales, top categories and payment methods](07_Dashboard_Screenshots/PowerBI_Sales_Overview.png)

## What I would investigate next

| Finding | Decision it informs |
| --- | --- |
| São Paulo (SP) recorded 5.07M in sales and Rio de Janeiro (RJ) recorded 1.76M. Average order value was higher in RJ at 142.48 versus 125.12 in SP. | Compare items per order and item prices within the same categories before testing a bundle offer in SP. |
| November was the strongest sales month in the 2017 view. | Compare units sold by category in October, November and December before planning seasonal inventory. One peak alone does not establish an annual pattern. |
| Credit cards accounted for 78.5% of the amount paid on delivered orders. | Prioritize card-payment reconciliation. A customer can split one order across several payment methods. |

## Results and checks

The MySQL check matched all seven values shown in the unfiltered Power BI report at display precision. The 2017 column shows a separate Power BI filter selection with all states included.

| Measure | All years | 2017 | Definition |
| --- | ---: | ---: | --- |
| Delivery rate | 97.02% | 96.29% | Delivered orders divided by all orders |
| Sales | 13.22M | 5.96M | Sum of item prices for delivered orders |
| Orders | 99K | 45K | Distinct order IDs, all statuses |
| Customers | 96K | 44K | Distinct values of `customer_unique_id` |
| Average order value | 137.04 | 137.31 | Delivered item sales divided by delivered orders |
| Freight | 2.20M | 958.63K | Sum of freight charges for delivered items |
| Payments | 15.42M | 6.92M | Sum of payment amounts on delivered orders |

Amounts retain the source currency. K means thousand and M means million. Shares calculated from rounded dashboard values are approximate. Delivery rate measures the share of orders with delivered status. On-time delivery requires a separate comparison of actual and estimated arrival dates.

## How the analysis works

- **Order and customer counts.** I used `order_id` for orders and `customer_unique_id` for people. The order-specific `customer_id` links each order to its customer record.
- **Sales and payments.** I calculated item totals and payment totals separately. Joining two item rows directly to two payment rows for the same order would produce four rows and inflate both amounts.
- **Categories and dates.** I joined products to the translation table, formatted the English category labels in Power Query and grouped sales by purchase month. The visible trend spans September 2016 to August 2018. For year-over-year analysis, compare the same months in each year.
- **Validation.** I compared independently calculated SQL values with the displayed report values. A match at two decimal places or in thousands does not establish that every underlying transaction balances.

<details>
<summary>View the seven MySQL results</summary>

![Seven MySQL results matching the all-years Power BI measures at display precision](07_Dashboard_Screenshots/SQL_KPI_Validation.png)

</details>

## Reproduce the checks

1. Use the [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce). The MySQL schema is named `ecommerce`. The four tables needed for the KPI check are `orders`, `customers`, `order_items` and `payments`. Category analysis also uses `products` and `category_translation`.
2. In Power BI Desktop, open `06_Power_BI/Ecommerce_Sales_Dashboard.pbix`. On **Sales Overview**, set **Order Year** and **Customer State** to **All**. Use **Order Year → 2017** to reproduce the 2017 figures, then reset the filter.
3. With the database populated, run `04_SQL/PowerBI_KPI_Validation.sql` in MySQL Workbench. The query compares the unfiltered data with the seven reference values. Review any `CHECK` or `NO DATA` rows before interpreting the results.

The dashboard screenshots and the PDF report are static. The Power BI file supports interactive filtering.
