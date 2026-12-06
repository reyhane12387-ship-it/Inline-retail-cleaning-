# Online-retail-cleaning-
Cleaning a messy retail dataset in SQL Server: duplicates, missing values, country names and cancelled invoices

# Online Retail II Data Cleaning (SQL Server / T-SQL)

## About this project

I did this project to practice cleaning a messy real dataset using only SQL. The data comes from an online shop and has duplicate rows, missing values, cancelled invoices and country names written in different ways. I cleaned it step by step in SQL Server and kept all the steps in one script.

- **Dataset:** Online Retail II (541,910 rows before cleaning)
- **Tools:** SQL Server 2022, SSMS
- **Database / table:** `retaildb` / `dbo.online_retail_2`
- **Script:** `online_retail_clean.sql`
- **Author:** Reyhaneh Sadeghian Zamani

## Columns

`Invoice`, `StockCode`, `Description`, `Quantity`, `InvoiceDate`, `Price`, `Customer_ID`, `Country`

## What I did

1. **Trimmed text columns.** Some values had extra spaces at the start or end, so I used `TRIM` on all text columns first. If I skip this, the same value can look different to SQL.
2. **Removed duplicates.** I used `ROW_NUMBER()` inside a CTE, partitioned by all columns, and deleted every row with `rn > 1`.
3. **Fixed country names.** I looked at `SELECT DISTINCT country` and changed `EIRE` to `Ireland`, `RSA` to `South Africa` and `European Community` to `Unspecified`.
4. **Checked missing values.** One query with `SUM(CASE WHEN ... )` counts the empty or NULL values in every column.
5. **Filled missing descriptions.** If a row had no description, I took the description from another row with the same `StockCode`.
6. **Deleted unusable rows.** I deleted rows where `Price = 0` and there is no `Customer_ID`, and rows where `Price` is NULL. They have no revenue and no customer, so I can't use them.
7. **Converted the date.** `InvoiceDate` was text, so I made a new column `invoicedate_dt` with `TRY_CONVERT(datetime, ...)` and checked that no value failed to convert.
8. **Flagged cancelled invoices.** Invoices that start with `C` get `is_cancelled = 1`. I did not delete them. I also looked at rows with negative `Quantity` that are not cancellations.
9. **Checked stock codes that are not products.** I listed codes that don't start with a number (for example `POST`, `BANK CHARGES`) to see what they are. I only checked them and did not delete them in this script.
10. **Final check.** I counted the rows again and counted rows with a missing `Customer_ID`.

## Row counts

| Step | Rows |
| Before cleaning | 541,910 |
| After cleaning | 534,168 |

In total I removed 7,742 rows (about 1.4%). These are the duplicates, the rows with price 0 and no customer, and the rows with a NULL price.

At the end, 132,565 rows (about 24.8%) still have no `Customer_ID`.

## Some decisions

- **Cancelled invoices are kept.** I only flagged them, because they are useful if I want to look at returns later.
- **Rows with a missing Customer ID but a real price are kept.** There are 132,565 of them. They are still real sales. I will leave them out only when I analyse customers.
- **I deleted rows with price 0 and no customer.** They have no value for any analysis.

## Example code

Removing duplicates:

```sql
with rownum as( select *, ROW_NUMBER() over( partition by invoice, stockcode,[description],
quantity,invoicedate,price,customer_id,country order by (select null)) as rn
from dbo.online_retail_2)
delete from rownum where rn >1
```

Filling missing descriptions from the same stock code:

```sql
update t1
set t1.[description]= d.[description]
from dbo.online_retail_2 as t1
join (select stockcode, max([description]) as [description]
		from dbo.online_retail_2
		where [description] is not null and [description] <> ''
		group by stockcode) as d
on t1.StockCode= d.StockCode
where t1.[description] is null or t1.[description] =''
```

## SQL skills used

| Skill | Where I used it |
| `TRIM`, `UPDATE`, `DELETE` | Cleaning text and removing rows |
| CTE + `ROW_NUMBER()` | Finding and deleting duplicates |
| `JOIN` with a subquery | Filling missing descriptions |
| `CASE WHEN`, `SUM` | Counting missing values, flagging cancelled invoices |
| `TRY_CONVERT`, `ALTER TABLE` | Converting the date
column and adding new columns |

## Mistakes I fixed on the way

- In my first duplicate query I wrote `'description'` with quotes, so SQL read it as a text and not as a column. After I removed the quotes the result was correct.
- In a `DELETE` I mixed `OR` and `AND` without brackets. SQL runs `AND` before `OR`, so it would have deleted more rows than I wanted. Now I put brackets around the `OR` part.
- A CTE with `WITH` gave an error when it came right after another statement. I ended the earlier statement with `;`.

## Limitations

- If one `StockCode` has more than one description, the filled value is just one of them (`MAX` picks one by alphabet).
- I did not check outliers in `Price` or `Quantity`.
- I only worked on the cleaning part here, there is no analysis yet.

## Next steps

I want to use the clean table to answer some questions: monthly revenue, top products, revenue by country and how many customers buy more than once.
