use retaildb

-- 0. row counts before cleaning
select count( *) as rows_before from dbo.online_retail_2
select count( *) from dbo.online_retail


-- 1. trim all text columns
update dbo.online_retail_2
set Invoice= trim(Invoice), StockCode= trim(StockCode),[description]=trim([Description])
, invoicedate= trim(invoicedate), customer_id= trim(customer_id),
country = trim(country)


-- 2. remove duplicates (after trim, so spaces do not hide duplicates)
with rownum as( select *, ROW_NUMBER() over( partition by invoice, stockcode,[description],
quantity,invoicedate,price,customer_id,country order by (select null)) as rn
from dbo.online_retail_2)
delete from rownum where rn >1

select count( *) as rows_after_dedup from dbo.online_retail_2


-- 3. standardize country names
select distinct country from dbo.online_retail_2 order by 1

update dbo.online_retail_2
set country= 'Ireland'
where Country='EIRE'

update dbo.online_retail_2
set country= 'Unspecified'
where Country='European Community'

update dbo.online_retail_2
set country= 'South Africa'
where Country='RSA'

select distinct country from dbo.online_retail_2 order by 1


-- 4. missing values summary
select  sum(case when invoice is null or invoice='' then 1 else 0 end) as invoice_miss,
		sum(case when stockcode is null or stockcode='' then 1 else 0 end) as stockcode_miss,
		sum(case when [description] is null or [description]='' then 1 else 0 end) as des_miss,
		sum(case when quantity is null  then 1 else 0 end) as qty_miss,
		sum(case when invoicedate is null or invoicedate='' then 1 else 0 end) as invoicedate_miss,
		sum(case when price is null  then 1 else 0 end) as price_miss,
		sum(case when customer_id is null or customer_id='' then 1 else 0 end) as customer_id_miss,
		sum(case when country is null or country=''  then 1 else 0 end) as country_miss
		from dbo.online_retail_2


-- 5. fill missing description from the same stockcode (one description per stockcode)
select top 50 * from dbo.online_retail_2 where [description] is null or [description]=''

update t1
set t1.[description]= d.[description]
from dbo.online_retail_2 as t1
join (select stockcode, max([description]) as [description]
		from dbo.online_retail_2
		where [description] is not null and [description] <> ''
		group by stockcode) as d
on t1.StockCode= d.StockCode
where t1.[description] is null or t1.[description] =''


-- 6. delete rows that cannot be used
-- (this also covers rows with empty description + price 0 + no customer)
select count( *) from dbo.online_retail_2 where price =0 and Customer_ID is null

delete from dbo.online_retail_2 where price =0 and Customer_ID is null

delete from dbo.online_retail_2 where price is null

select top 50 * from dbo.online_retail_2 where price=0


-- 7. convert invoicedate to a real datetime column
-- run this alter line alone first (once), then run the rest
alter table dbo.online_retail_2 add invoicedate_dt datetime

update dbo.online_retail_2
set invoicedate_dt= try_convert(datetime,invoicedate)

-- must be 0
select count( *) as failed_dates from dbo.online_retail_2
where invoicedate is not null and invoicedate_dt is null


-- 8. flag cancelled invoices (do not delete them)
-- run this alter line alone first (once), then run the rest
alter table dbo.online_retail_2 add is_cancelled bit

update dbo.online_retail_2
set is_cancelled= case when invoice like 'C%' then 1 else 0 end

select count( *) from dbo.online_retail_2 where Quantity<0
select count( *) from dbo.online_retail_2 where is_cancelled=1

-- negative quantity but not a cancellation (adjustments, damaged goods ...)
select top 50 * from dbo.online_retail_2 where Quantity<0 and is_cancelled=0


-- 9. non-product stockcodes (POST, BANK CHARGES ...) - check before analysis
select distinct stockcode, [description] from dbo.online_retail_2
where stockcode not like '[0-9]%'
order by 1


-- 10. final check
select count( *) as rows_final from dbo.online_retail_2
select count( *) as customers_missing from dbo.online_retail_2 where customer_id is null or customer_id=''
