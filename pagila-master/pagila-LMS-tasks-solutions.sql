/*
1) Output the number of movies in each category, sorted descending.
2) Output the 10 actors whose movies rented the most, sorted in descending order.
3) Output the category of movies on which the most money was spent.
4) Print the names of movies that are not in the inventory. Write a query without using the IN operator.
5) Output the top 3 actors who have appeared the most in movies in the “Children” category. If several actors have the same number of movies, output all of them.
6) Output cities with the number of active and inactive customers (active - customer.active = 1). Sort by the number of inactive customers in descending order.
7) Output the category of movies that have the highest number of total rental hours in the city (customer.address_id in this city) and that start with the letter “a”. Do the same for cities that have a “-” in them. Write everything in one query.
*/

--//-- TASK 1 --//--
--Output the number of movies in each category, sorted descending.

-- variant 1 (There are nothing about the name, only counting from each category)
/*
SELECT COUNT(*) from film_category GROUP BY category_id
ORDER BY COUNT(*) DESC;
*/


--variant 2 (Probably expected output with using join and names with a combination count(*))
CREATE OR REPLACE VIEW TASK1 AS (
SELECT category.name, COUNT(*) FROM category 
LEFT JOIN film_category ON category.category_id = film_category.category_id
GROUP BY  category.name
ORDER BY COUNT(*) DESC
);


--//-- TASK 2 --//--
--Output the 10 actors whose movies rented the most, sorted in descending order.
CREATE OR REPLACE VIEW TASK2 AS
(
SELECT actor.first_name || ' ' || actor.last_name as fullname, COUNT(*) FROM inventory
LEFT JOIN rental ON inventory.inventory_id = rental.inventory_id
LEFT JOIN film ON inventory.film_id = film.film_id
LEFT JOIN film_actor ON film.film_id = film_actor.film_id
LEFT JOIN actor ON film_actor.actor_id	= actor.actor_id
GROUP BY actor.actor_id
ORDER BY COUNT(*) DESC
LIMIT 10
);

--//-- TASK 3 --//--
--3) Output the category of movies on which the most money was spent.
CREATE OR REPLACE VIEW TASK3 AS (
SELECT category.name AS "Category name",SUM(payment.amount) AS "Income"
FROM category
LEFT JOIN film_category ON film_category.category_id = category.category_id
LEFT JOIN film ON film.film_id = film_category.film_id
LEFT JOIN inventory ON inventory.film_id = film.film_id
LEFT JOIN rental ON rental.inventory_id = inventory.inventory_id
LEFT JOIN payment ON payment.rental_id = rental.rental_id
GROUP BY category.name
ORDER BY "Income" DESC
LIMIT 1
);

--//-- TASK 4 --//--
/*
4) Print the names of movies that are not in the inventory. 
Write a query without using the IN operator.
*/
CREATE OR REPLACE VIEW TASK4 AS (
select film.title, count(inventory.film_id) AS "Amount"
FROM film
FULL JOIN inventory ON inventory.film_id = film.film_id
GROUP BY film.film_id
HAVING COUNT(inventory.film_id) = 0);


--//-- TASK 5 --//--

/*
5) Output the top 3 actors who have appeared the most in movies in the “Children” category.
If several actors have the same number of movies, output all of them.
*/

CREATE OR REPLACE VIEW TASK5 AS (
WITH ChildrenActors as (
SELECT DISTINCT actor.actor_id,actor.first_name || ' ' || actor.last_name AS "Full name", COUNT(film.film_id) AS "Movies amount"
FROM actor
LEFT JOIN film_actor ON film_actor.actor_id = actor.actor_id
LEFT JOIN film ON film.film_id = film_actor.film_id
LEFT JOIN film_category ON film_category.film_id = film.film_id
LEFT JOIN category ON category.category_id = film_category.category_id
WHERE category.name IN ('Children')
GROUP BY actor.actor_id
ORDER BY "Movies amount" DESC
),
RankedActors AS (SELECT 	actor_id,
		"Full name",
		"Movies amount",
		DENSE_RANK() OVER (
		ORDER BY "Movies amount" DESC
	) "Rank"
FROM ChildrenActors)
SELECT * 
FROM RankedActors
WHERE "Rank" < 4
);


--//-- TASK 6 --//-- 
-- 6) Output cities with the number of active and inactive customers (active - customer.active = 1). 
-- Sort by the number of inactive customers in descending order.
CREATE OR REPLACE VIEW TASK6 AS (
SELECT 
	city.city, 
	SUM(CASE WHEN customer.active = 1 then 1 else 0 END) AS "Active customers",
	SUM(CASE WHEN customer.active = 0 then 1 else 0 END) AS "Inactive customers",
	Count(customer.active) AS "Overral amount"
FROM customer
LEFT JOIN address ON address.address_id = customer.address_id
LEFT JOIN city ON city.city_id = address.city_id
GROUP BY city.city_id
ORDER BY "Overral amount" DESC
);

--//-- TASK7 --//--
-- 7) Output the category of movies that have the highest number of total rental hours in the city (customer.address_id in this city) 
-- and that start with the letter “a”. Do the same for cities that have a “-” in them. Write everything in one query.
CREATE OR REPLACE VIEW TASK7 AS 
(
	(
		WITH TimeRentedLikeA AS (SELECT *,(return_date - rental_date) AS "Time rented" 
		FROM category
		LEFT JOIN film_category ON film_category.category_id = category.category_id
		LEFT JOIN film ON film.film_id = film_category.film_id
		LEFT JOIN inventory ON inventory.film_id = film.film_id
		LEFT JOIN rental ON inventory.inventory_id = rental.inventory_id
		LEFT JOIN customer ON customer.customer_id = rental.customer_id
		LEFT JOIN address ON customer.address_id = address.address_id
		LEFT JOIN city ON city.city_id = address.city_id
		WHERE return_date IS NOT NULL AND (LOWER(city.city) LIKE ('a%')) 
		ORDER BY city.city, "Time rented" DESC)
		SELECT name, SUM("Time rented") AS "Overall rental time", 'Cities starting with A' AS "Filter"
		FROM TimeRentedLikeA
		GROUP BY "name"
		ORDER BY "Overall rental time" DESC
		LIMIT 1
	)
	UNION
	(
		WITH TimeRentedLikeMinus AS (SELECT *,(return_date - rental_date) AS "Time rented" 
		FROM category
		LEFT JOIN film_category ON film_category.category_id = category.category_id
		LEFT JOIN film ON film.film_id = film_category.film_id
		LEFT JOIN inventory ON inventory.film_id = film.film_id
		LEFT JOIN rental ON inventory.inventory_id = rental.inventory_id
		LEFT JOIN customer ON customer.customer_id = rental.customer_id
		LEFT JOIN address ON customer.address_id = address.address_id
		LEFT JOIN city ON city.city_id = address.city_id
		WHERE return_date IS NOT NULL AND (LOWER(city.city) LIKE ('%-%')) 
		ORDER BY city.city, "Time rented" DESC)
		SELECT name, SUM("Time rented") AS "Overall rental time", 'Cities with -' AS "Filter"
		FROM TimeRentedLikeMinus
		GROUP BY "name"
		ORDER BY "Overall rental time" DESC
		LIMIT 1
	)
);


COPY (SELECT * FROM TASK1) TO '/output/task1.csv' WITH CSV HEADER;
COPY (SELECT * FROM TASK2) TO '/output/task2.csv' WITH CSV HEADER;
COPY (SELECT * FROM TASK3) TO '/output/task3.csv' WITH CSV HEADER;
COPY (SELECT * FROM TASK4) TO '/output/task4.csv' WITH CSV HEADER;
COPY (SELECT * FROM TASK5) TO '/output/task5.csv' WITH CSV HEADER;
COPY (SELECT * FROM TASK6) TO '/output/task6.csv' WITH CSV HEADER;
COPY (SELECT * FROM TASK7) TO '/output/task7.csv' WITH CSV HEADER;










