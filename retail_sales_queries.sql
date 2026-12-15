CREATE TABLE IF NOT EXISTS retail_sales (
    order_id VARCHAR(20) PRIMARY KEY,
    order_date DATE NOT NULL,
    region VARCHAR(20),
    city VARCHAR(30),
    category VARCHAR(30),
    product VARCHAR(50),
    sales_channel VARCHAR(20),
    payment_mode VARCHAR(20),
    quantity INT,
    unit_price NUMERIC(10, 2),
    discount_pct NUMERIC(5, 2),
    gross_sales NUMERIC(12, 2),
    discount_amount NUMERIC(12, 2),
    net_sales NUMERIC(12, 2),
    total_cost NUMERIC(12, 2),
    profit NUMERIC(12, 2),
    customer_rating NUMERIC(3, 1)
);


SELECT * FROM retail_sales;


--Overall KPIs (total orders,total_units, net sales, profit, margin %, average rating)

SELECT
    COUNT(*) AS total_orders,
    SUM(quantity) AS total_units,
    ROUND(SUM(net_sales), 2) AS total_net_sales,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND((SUM(profit) / NULLIF(SUM(net_sales), 0)) * 100, 2) AS profit_margin_pct,
    ROUND(AVG(customer_rating), 2) AS avg_rating
FROM retail_sales;

--Sales & profit by category (matches your Excel PivotTable):

SELECT
    category,
    COUNT(*) AS order_count,
    ROUND(SUM(net_sales), 2) AS total_net_sales,
    ROUND(SUM(profit), 2) AS total_profit
FROM retail_sales
GROUP BY category
ORDER BY total_net_sales DESC;


--Sales & profit by region and payment mode (matches your Excel Slicers)

SELECT
    region,
    payment_mode,
    COUNT(*) AS order_count,
    ROUND(SUM(net_sales), 2) AS total_net_sales,
    ROUND(SUM(profit), 2) AS total_profit
FROM retail_sales
GROUP BY region, payment_mode
ORDER BY region, total_net_sales DESC;

--Top 5 products by profit
SELECT
    product,
    category,
    ROUND(SUM(net_sales), 2) AS total_net_sales,
    ROUND(SUM(profit), 2) AS total_profit
FROM retail_sales
GROUP BY product, category
ORDER BY total_profit DESC
LIMIT 5;

--Which categories generate high revenue but low profit margins

SELECT
    category,
    ROUND(SUM(net_sales), 2) AS total_net_sales,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND((SUM(profit) / NULLIF(SUM(net_sales), 0)) * 100, 2) AS profit_margin_pct
FROM retail_sales
GROUP BY category
ORDER BY profit_margin_pct ASC;

--Which cities drive the highest net sales and order volume within each region

SELECT
    region,
    city,
    COUNT(order_id) AS total_orders,
    ROUND(SUM(net_sales), 2) AS total_net_sales,
    ROUND(SUM(profit), 2) AS total_profit
FROM retail_sales
GROUP BY region, city
ORDER BY region, total_net_sales DESC;

--each category's percentage share of total company net sales

SELECT
    category,
    ROUND(SUM(net_sales), 2) AS category_net_sales,
    ROUND(
        (SUM(net_sales) * 100.0) / SUM(SUM(net_sales)) OVER (),
        2
    ) AS pct_share_of_total_sales
FROM retail_sales
GROUP BY category
ORDER BY pct_share_of_total_sales DESC;

--discount behavior (discount_pct) affect average profit and customer ratings

SELECT
    CASE
        WHEN discount_pct = 0 THEN '0% (No Discount)'
        WHEN discount_pct <= 0.10 THEN 'Up to 10%'
        WHEN discount_pct <= 0.20 THEN '11% to 20%'
        ELSE 'Above 20%'
    END AS discount_bucket,
    COUNT(*) AS order_count,
    ROUND(AVG(profit), 2) AS avg_profit_per_order,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND(AVG(customer_rating), 2) AS avg_rating
FROM retail_sales
GROUP BY discount_bucket
ORDER BY avg_profit_per_order DESC;

--top 2 highest-profit products inside each category

WITH ranked_products AS (
    SELECT
        category,
        product,
        ROUND(SUM(net_sales), 2) AS total_net_sales,
        ROUND(SUM(profit), 2) AS total_profit,
        DENSE_RANK() OVER (
            PARTITION BY category
            ORDER BY SUM(profit) DESC
        ) AS profit_rank
    FROM retail_sales
    GROUP BY category, product
)
SELECT
    category,
    product,
    total_net_sales,
    total_profit,
    profit_rank
FROM ranked_products
WHERE profit_rank <= 2
ORDER BY category, profit_rank;

--Average Order Value (AOV) by Sales Channel

SELECT
    sales_channel,
    COUNT(order_id) AS total_orders,
    ROUND(SUM(net_sales), 2) AS total_net_sales,
    ROUND(SUM(net_sales) / NULLIF(COUNT(order_id), 0), 2) AS avg_order_value,
    ROUND(SUM(profit), 2) AS total_profit
FROM retail_sales
GROUP BY sales_channel
ORDER BY avg_order_value DESC;

--Payment Mode Preference on High-Value Orders

SELECT
    payment_mode,
    COUNT(*) AS total_orders,
    COUNT(*) FILTER (WHERE net_sales >= 3000) AS high_value_orders,
    ROUND(
        (COUNT(*) FILTER (WHERE net_sales >= 3000) * 100.0) / NULLIF(COUNT(*), 0),
        2
    ) AS pct_high_value_orders,
    ROUND(AVG(net_sales), 2) AS avg_net_sales
FROM retail_sales
GROUP BY payment_mode
ORDER BY avg_net_sales DESC;

