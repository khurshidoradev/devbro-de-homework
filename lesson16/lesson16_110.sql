--Вывести отчёт показывающий по сотрудникам суммы продаж SUM(unit_price*quantity), и сопоставляющий их со средним
--значением суммы продаж по сотрудникам (AVG по SUM(unit_price*quantity)) сортированный по сумме продаж по убыванию.

SELECT employee_id, sales_total, AVG(sales_total) OVER() AS avg_sales
FROM (
	SELECT employee_id, SUM(unit_price * quantity) AS sales_total
	FROM order_details
	JOIN orders USING (order_id)
	GROUP BY employee_id
) 
ORDER BY sales_total DESC;

--Вывести ранг сотрудников по их зарплате, без пропусков. Также вывести имя, фамилию и должность.

SELECT first_name, last_name, title, salary,
	DENSE_RANK() OVER(ORDER BY salary ) AS salary_rank
FROM employees;