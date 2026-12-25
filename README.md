# What drives revenue, and how much do late deliveries hurt reviews?

An analysis of about 98,000 real orders from Olist, a Brazilian online marketplace, using Python (Google Colab), SQL Server (Visual Studio), Excel and Power BI.

![Sales page of the Power BI dashboard](outputs/charts/dashboard_sales.png)

## Findings

1. **Growth came from more orders, not bigger ones.** January to August revenue rose from R$ 3.08M in 2017 to R$ 7.34M in 2018. About 99% of that rise came from order count. Revenue per order stayed near R$ 137.
2. **Revenue is concentrated by place.** Three of 27 states (SP, RJ, MG) bring in 63% of revenue. Product categories are more spread out: the largest, health and beauty, is 9%.
3. **Late orders score about two stars lower.** On-time orders average 4.29 and late orders 2.27. The gap is still 1.96 (95% interval 1.85 to 2.06) when comparing only orders from the same state and month.
4. **Customers complain while they are still waiting.** 70% of the reviews on late orders were written before the parcel arrived.
5. **Lateness comes in bursts.** 6.8% of delivered orders were late, but November 2017, February 2018 and March 2018 hold 48% of all late orders and only 22% of deliveries. Rio de Janeiro has a 12.1% late rate against 4.5% in São Paulo.
6. **Almost nobody comes back.** Only 3.0% of customers ordered more than once.

**What I would recommend:** plan extra carrier capacity for peak months, start with Rio de Janeiro, and message customers before the promised date passes.

**What the data cannot show:** these are observed orders, not an experiment, so the link between lateness and reviews is strong but not proof of cause. Customers whose first order was late came back slightly less often within 180 days (1.4% against 2.0%), but few people return at all, and that comparison is not adjusted for state or month.

![Average review score by how late the order arrived](outputs/charts/2_reviews_by_lateness.png)

## How each tool is used

| Order | Tool | Job | Files |
|---|---|---|---|
| 1 | Python in Google Colab | Clean the data, draw charts, compare late and on-time orders fairly, group customers | `colab/olist_analysis.ipynb` |
| 2 | SQL Server in Visual Studio | Hold the tables and the business rules, answer the main questions | `sql/01` to `sql/04` |
| 3 | Microsoft Excel | Check the SQL numbers, pivot tables, what-if sheet for faster delivery | `excel/olist_checks_and_whatif.xlsx` |
| 4 | Power BI Desktop | Interactive dashboard: Sales, Delivery, Customers | `powerbi/OlistDashboard.pbip` |

Choose **Code > Download ZIP**, unzip it, and rename the folder to `C:\olist-project`, so that this README is at `C:\olist-project\README.md`. The cleaned files are already inside, so you can do the steps in any order.

## 1. Python in Google Colab

1. Open [colab.research.google.com](https://colab.research.google.com), choose **File > Upload notebook** and pick `colab/olist_analysis.ipynb`.
2. Choose **Runtime > Run all**. The notebook fetches the raw data by itself.
3. The last cell downloads `olist-export.zip`. You need it only if you changed something: unzip it into `C:\olist-project` and replace the old files.

## 2. SQL in Visual Studio

You need the **Data storage and processing** workload. If it is missing, open Visual Studio Installer, choose **Modify**, and tick it. It includes SQL Server Data Tools and LocalDB, a small SQL Server that runs on your own computer.

1. In Visual Studio, open `sql/01_create_tables.sql` with **File > Open > File**.
2. Press **Execute** (Ctrl+Shift+E). When asked for a server, enter `(localdb)\MSSQLLocalDB` with Windows Authentication. If the first try times out, wait a few seconds and try again.
3. Do the same with `02_load_data.sql`, `03_views.sql` and `04_analysis.sql`, in that order.

`02_load_data.sql` ends with a small table in which every line should say OK. If your folder is not `C:\olist-project`, change `@folder` near the top of that file first. The results of `04_analysis.sql` are also saved in `outputs/sql/` for comparison.

The scripts also work on any other SQL Server from 2017 on, but `02_load_data.sql` reads the files from the computer where the server runs.

## 3. Excel

Open `excel/olist_checks_and_whatif.xlsx`. On the **What-if** sheet, change the yellow cells. The **SQL check** sheet compares the SQL results with Excel's own formulas.

## 4. Power BI

1. Open `powerbi\OlistDashboard.pbip` in a current version of Power BI Desktop (free, Windows).
2. Click **Refresh**. If you unzipped somewhere else, first go to **Transform data > Edit parameters** and set `DataFolder` to your `powerbi\data\` folder, with the backslash at the end.
3. With no slicer selected, the cards should show the numbers below.

| Card | Expected |
|---|---|
| Revenue | R$ 13,494,401 (the card shows R$ 13.49M) |
| Order Count | 98,207 |
| Revenue per Order | R$ 137.41 |
| Average Review | 4.12 |
| Late % | 6.8% |
| Late Orders | 6,534 |
| Average Delivery Days | 12.5 |
| Customer Count | 94,990 |
| Repeat Customer % | 3.0% |

The dashboard was opened and refreshed in Power BI Desktop on 25 December 2026, and the cards showed these numbers. If the report does not open, load the four CSV files in `powerbi\data` with **Get data > Text/CSV**, and connect `order_items.order_id` to `orders.order_id`, `orders.customer_unique_id` to `customers.customer_unique_id`, and `orders.order_date` to `dates.date`. The measures are at the top of `powerbi\OlistDashboard.SemanticModel\definition\tables\Orders.tmdl`.

Clicking a product category does not filter the other charts, because one order can hold several categories.

## Definitions

- **Revenue:** item prices without freight. Cancelled and unavailable orders are left out.
- **Late:** delivered on a later calendar day than promised. The promised time is stored as midnight, so comparing exact times would also count parcels that arrived on the promised day and give 8.1% instead of 6.8%.
- **Customer:** `customer_unique_id`. The other field, `customer_id`, changes with every order.
- **Review:** the latest one, for the 551 cases where an order had an extra review.
- **Trends:** January 2017 to August 2018. Months outside that range hold too few orders.
- **Customer groups:** k-means on days since last order, number of orders and spend. The groups overlap (silhouette 0.34), so treat them as a useful way to split customers, not as sharply separate types.

Every cleaning decision is listed in `data/cleaning_log.csv`.

## Data and licence

Source: [olist/work-at-olist-data](https://github.com/olist/work-at-olist-data) on GitHub, published by Olist under the MIT licence. The same dataset is [on Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) under CC BY-NC-SA 4.0 (non-commercial, credit required). Credit Olist wherever you show this project. The geolocation file is not used here.
