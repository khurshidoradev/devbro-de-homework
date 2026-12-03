-- 1. Создайте функцию, которая делает бэкап таблицы customers (копирует все данные в другую таблицу), 
-- предварительно стирая таблицу для бэкапа, если такая уже существует (чтобы в случае многократного запуска
-- таблица для бэкапа перетиралась).

CREATE OR REPLACE FUNCTION backup_customers() RETURNS void AS $$
	DROP TABLE IF EXISTS customers_backup;
	
	CREATE TABLE customers_backup AS
	SELECT * FROM customers;
$$ LANGUAGE SQL;

SELECT * FROM backup_customers();
-- 2. Создать функцию, которая возвращает средний фрахт (freight) по всем заказам

CREATE OR REPLACE FUNCTION average_freight() RETURNS float8 AS $$
	SELECT AVG(freight)
	FROM orders
$$ LANGUAGE SQL;

SELECT * FROM average_freight();
-- 3. Написать функцию, которая принимает два целочисленных параметра, используемых как нижняя и верхняя границы 
-- для генерации случайного числа в пределах этой границы (включая сами граничные значения).
-- Функция random генерирует вещественное число от 0 до 1.
-- Необходимо вычислить разницу между границами и прибавить единицу.
-- На полученное число умножить результат функции random() и прибавить к результату значение нижней границы.
-- Применить функцию floor() к конечному результату, чтобы не "уехать" за границу и получить целое число.

CREATE OR REPLACE FUNCTION random_between(low int, high int) RETURNS int AS $$
BEGIN 
	RETURN floor(random() * (high - low + 1) + low);
END;
$$ LANGUAGE plpgsql;

-- 4. Создать функцию, которая возвращает самые низкую и высокую зарплаты среди сотрудников заданного города

CREATE OR REPLACE FUNCTION salary_by_city(city_name varchar, OUT min_salary numeric, OUT max_salary numeric) AS $$
	SELECT MIN(salary), MAX(salary)
	FROM employees
	WHERE city = city_name
$$ LANGUAGE SQL;

SELECT * FROM salary_by_city('London');
-- 5. Создать функцию, которая корректирует зарплату на заданный процент,  но не корректирует зарплату, если её 
-- уровень превышает заданный уровень при этом верхний уровень зарплаты по умолчанию равен 70, а процент
-- коррекции равен 15%.

CREATE OR REPLACE FUNCTION correct_salary(upper_salary numeric DEFAULT 70, correction_percent numeric DEFAULT 0.15)
RETURNS void AS $$
	UPDATE employees
	SET salary = salary + (salary * correction_percent)
	WHERE salary <= upper_salary
$$ LANGUAGE SQL;

SELECT correct_salary();
SELECT salary FROM employees ORDER BY salary;
-- 6. Модифицировать функцию, корректирующую зарплату таким образом, чтобы в результате коррекции, она так же 
-- выводила бы измененные записи.
DROP FUNCTION correct_salary(numeric, numeric);

CREATE OR REPLACE FUNCTION correct_salary(upper_salary numeric DEFAULT 70, correction_percent numeric DEFAULT 0.15)
RETURNS SETOF employees AS $$
	UPDATE employees
	SET salary = salary + (salary * correction_percent)
	WHERE salary <= upper_salary
	RETURNING *;
$$ LANGUAGE SQL;

SELECT * FROM correct_salary();
-- 7. Модифицировать предыдущую функцию так, чтобы она возвращала только колонки last_name, first_name, title,
-- salary
DROP FUNCTION correct_salary(numeric, numeric);

CREATE OR REPLACE FUNCTION correct_salary(upper_salary numeric DEFAULT 70, correction_percent numeric DEFAULT 0.15)
RETURNS TABLE (last_name text, first_name text, title text, salary numeric) AS $$
	UPDATE employees
	SET salary = salary + (salary * correction_percent)
	WHERE salary <= upper_salary
	RETURNING last_name, first_name, title, salary;
$$ LANGUAGE SQL;

SELECT * FROM correct_salary();
-- 8. Написать функцию, которая принимает метод доставки и возвращает записи из таблицы orders в которых freight
-- меньше значения, определяемого по следующему алгоритму:
-- ищем максимум фрахта (freight) среди заказов по заданному методу доставки
-- корректируем найденный максимум на 30% в сторону понижения
-- вычисляем среднее значение фрахта среди заказов по заданному методу доставки
-- вычисляем среднее значение между средним найденным на предыдущем шаге и скорректированным максимумом
-- возвращаем все заказы в которых значение фрахта меньше найденного на предыдущем шаге среднего

CREATE OR REPLACE FUNCTION orders_by_ship(ship_method int) RETURNS SETOF orders AS $$
DECLARE 
	average numeric;
	maximum numeric;
	middle numeric;
BEGIN 
	SELECT MAX(freight) INTO maximum
	FROM orders
	WHERE ship_via = ship_method;

	SELECT AVG(freight) INTO average
	FROM orders
	WHERE ship_via = ship_method;
	
	maximum = maximum - (maximum * 0.3);

	middle = (maximum + average) / 2;

	RETURN QUERY
	SELECT * 
	FROM orders
	WHERE freight < middle;
END
$$ LANGUAGE plpgsql;

SELECT * FROM orders_by_ship(2);
-- 9. Написать функцию, которая принимает:
-- уровень зарплаты, максимальную зарплату (по умолчанию 80) минимальную зарплату (по умолчанию 30), коэффициент
-- роста зарплаты (по умолчанию 20%)
-- Если зарплата выше минимальной, то возвращает false
-- Если зарплата ниже минимальной, то увеличивает зарплату на коэффициент роста и проверяет не станет ли зарплата
--после повышения превышать максимальную.
-- Если превысит - возвращает false, в противном случае true.
--Проверить реализацию, передавая следующие параметры
--(где c - уровень з/п, max - макс. уровень з/п, min - минимальный уровень з/п, r - коэффициент):
--c = 40, max = 80, min = 30, r = 0.2 - должна вернуть false
--c = 79, max = 81, min = 80, r = 0.2 - должна вернуть false
--c = 79, max = 95, min = 80, r = 0.2 - должна вернуть true

CREATE OR REPLACE FUNCTION salary_increase(
	old_salary numeric,
	max_salary numeric DEFAULT 80,
	min_salary numeric DEFAULT 30,
	correction_rate numeric DEFAULT 0.2) RETURNS bool AS $$
DECLARE 
	new_salary numeric;
BEGIN
	IF old_salary >= max_salary OR old_salary >= min_salary THEN RETURN false;
	END IF;

	IF old_salary < min_salary THEN
		new_salary = old_salary + (old_salary * correction_rate);
	END IF;

	IF new_salary > max_salary THEN RETURN false;
	ELSE RETURN true;
	END IF;
END
$$ LANGUAGE plpgsql;

SELECT salary_increase(40, 80, 30, 0.2);
SELECT salary_increase(79, 81, 80, 0.2);
SELECT salary_increase(79, 95, 80, 0.2);


