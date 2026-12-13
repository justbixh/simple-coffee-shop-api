# Talking to the database directly

The API is one way into MySQL. The `mysql` command-line tool is another. It's a client too, just like the API, and it's the quickest way to see what's really in the tables. Every output below is copied from a real run against this project's database.

Start the database first, from the project folder:

```bash
docker compose up -d
```

## What you're connecting to

| | |
|---|---|
| Server | MySQL 8.4, running in the Docker container `simple-coffee-shop-api-mysql-1` |
| Address | `127.0.0.1`, port `3306` |
| Database | `coffee` |
| User / password | `coffee` / `coffee` (the API uses this one) |
| Admin user | `root` / `rootpass` (can see and change everything) |

These come from `docker-compose.yml`. They're fine for learning on your own machine, not for a real server.

## 1. Open the MySQL prompt

You don't need to install anything. The `mysql` tool already lives inside the container:

```bash
docker compose exec mysql mysql -ucoffee -p coffee
```

Read it as: *in the `mysql` service, run the program `mysql`, as user `coffee`, ask me for a password (`-p`), and open database `coffee`*. Type `coffee` when it asks. You'll see:

```
mysql>
```

You're now typing SQL straight to the server. Rules at this prompt:

- **End every statement with `;`.** Without it, MySQL waits for more and shows `->`. Type `;` and press Enter to finish.
- End with `\G` instead of `;` to print each row as a list. That's handy when a row is too wide for the screen.
- `exit` (or Ctrl+D) leaves. Ctrl+C cancels the line you're typing.
- Keywords like `SELECT` work in any case. Upper case is only a habit that makes them stand out.

### Or step inside the container first

`docker compose exec` runs any program inside the running container. Ask it for `bash` and you get a shell *inside* it, as if you'd logged in to the MySQL machine:

```bash
docker compose exec mysql bash
```

The prompt changes to `bash-5.1#`. You're now root inside a small Oracle Linux system whose only job is running MySQL. From here:

```bash
mysql -ucoffee -p coffee                  # the same MySQL prompt as above
mysqladmin -ucoffee -pcoffee status       # is the server up? uptime, threads, queries
ls /var/lib/mysql/coffee                  # the actual data file: menu.ibd
ls /docker-entrypoint-initdb.d            # init.sql, mounted from the project folder
exit                                      # back to your Mac
```

`menu.ibd` is the `menu` table on disk. It sits in the `mysql_data` Docker volume, which is why your data survives restarts. Look, don't touch: edit data through SQL, never by changing these files.

The image is kept minimal, so everyday tools like `hostname` and `which` aren't there. Use `command -v mysql` instead of `which mysql`.

Here `mysql` is used twice: first as the **service** name from `docker-compose.yml`, then as the **program** to run. `docker compose ps` shows the container's full name, `simple-coffee-shop-api-mysql-1`. Plain Docker needs that full name: `docker exec -it simple-coffee-shop-api-mysql-1 bash`.

> **Prefer installing the tool on your Mac?** `brew install mysql-client`, then
> `mysql -h 127.0.0.1 -P 3306 -ucoffee -p coffee`.
> Use `127.0.0.1`, not `localhost`: with `localhost` the tool looks for a local socket file instead of the Docker port.

## 2. Look around

```sql
SHOW TABLES;
```
```
+------------------+
| Tables_in_coffee |
+------------------+
| menu             |
+------------------+
```

```sql
DESCRIBE menu;
```
```
+------------+-------------------------------+------+-----+-------------------+-------------------+
| Field      | Type                          | Null | Key | Default           | Extra             |
+------------+-------------------------------+------+-----+-------------------+-------------------+
| id         | int                           | NO   | PRI | NULL              | auto_increment    |
| name       | varchar(100)                  | NO   |     | NULL              |                   |
| category   | enum('coffee','tea','pastry') | NO   |     | NULL              |                   |
| price      | decimal(6,2)                  | NO   |     | NULL              |                   |
| available  | tinyint(1)                    | NO   |     | 1                 |                   |
| created_at | timestamp                     | NO   |     | CURRENT_TIMESTAMP | DEFAULT_GENERATED |
+------------+-------------------------------+------+-----+-------------------+-------------------+
```

`BOOLEAN` shows up as `tinyint(1)`: MySQL stores true and false as `1` and `0`. `PRI` marks the primary key.

## 3. Read data

All rows:

```sql
SELECT id, name, category, price, available FROM menu;
```
```
+----+--------------+----------+-------+-----------+
| id | name         | category | price | available |
+----+--------------+----------+-------+-----------+
|  1 | Espresso     | coffee   |  3.00 |         1 |
|  2 | Flat White   | coffee   |  4.50 |         1 |
|  3 | Cappuccino   | coffee   |  4.25 |         1 |
|  4 | Cold Brew    | coffee   |  4.75 |         0 |
|  5 | Masala Chai  | tea      |  3.50 |         1 |
|  6 | Green Tea    | tea      |  3.00 |         1 |
|  7 | Croissant    | pastry   |  3.25 |         1 |
|  8 | Banana Bread | pastry   |  3.75 |         1 |
+----+--------------+----------+-------+-----------+
```

Filter and sort: coffees you can order now, cheapest first.

```sql
SELECT name, price FROM menu
WHERE category = 'coffee' AND available = TRUE
ORDER BY price;
```
```
+------------+-------+
| name       | price |
+------------+-------+
| Espresso   |  3.00 |
| Cappuccino |  4.25 |
| Flat White |  4.50 |
+------------+-------+
```

Cold Brew is missing because `available` is `0`.

Count and average per category:

```sql
SELECT category, COUNT(*) AS items, AVG(price) AS avg_price
FROM menu GROUP BY category;
```
```
+----------+-------+-----------+
| category | items | avg_price |
+----------+-------+-----------+
| coffee   |     4 |  4.125000 |
| tea      |     2 |  3.250000 |
| pastry   |     2 |  3.500000 |
+----------+-------+-----------+
```

One row, printed as a list with `\G`:

```sql
SELECT name, price FROM menu WHERE id = 1\G
```
```
*************************** 1. row ***************************
 name: Espresso
price: 3.00
```

## 4. Change data, safely

Wrap practice changes in a **transaction**. `START TRANSACTION` holds your changes, `ROLLBACK` throws them all away, and `COMMIT` keeps them.

```sql
START TRANSACTION;

INSERT INTO menu (name, category, price) VALUES ('Mocha', 'coffee', 4.95);
UPDATE menu SET price = 5.25 WHERE name = 'Mocha';
SELECT id, name, price FROM menu WHERE name = 'Mocha';
```
```
+----+-------+-------+
| id | name  | price |
+----+-------+-------+
| 11 | Mocha |  5.25 |
+----+-------+-------+
```

```sql
DELETE FROM menu WHERE name = 'Mocha';

ROLLBACK;   -- undo all of the above. Use COMMIT; to keep it instead.
```

After each `INSERT`, `UPDATE` or `DELETE`, MySQL prints `Query OK, 1 row affected`. That's the same count the API logs as `1 rows affected`. Your id may not be 11: ids keep counting up and are never reused, even after a rollback.

Two things to know:

- **Without `START TRANSACTION`, every statement is saved the moment you press Enter.** There's no undo. An `UPDATE` or `DELETE` without a `WHERE` changes *every row*.
- **The API sees your changes right away.** Commit a new item here, then run `curl localhost:8000/menu` and it's in the list. The API and this prompt are two clients of the same server.

## 5. Run SQL without opening the prompt

One statement, with `-e`:

```bash
docker compose exec mysql mysql -ucoffee -pcoffee coffee -e "SELECT name, price FROM menu WHERE category = 'tea'"
```

A whole `.sql` file. `-T` lets the file flow in through `<`:

```bash
docker compose exec -T mysql mysql -ucoffee -pcoffee coffee < my_queries.sql
```

Putting the password right after `-p` (no space) skips the question. MySQL warns about it every time: `[Warning] Using a password on the command line interface can be insecure.` That's expected here. On a shared machine, use plain `-p` and type the password.

## 6. Peek at how the server works

**Who is connected?** Log in as root to see every connection:

```bash
docker compose exec mysql mysql -uroot -prootpass -e "SHOW PROCESSLIST"
```

With the API running you'll see its **5 pooled connections** sitting in `Sleep`. They're opened at startup and kept open. With the API stopped, only MySQL's own `event_scheduler` and your own query are left.

**How will MySQL find the rows?** Put `EXPLAIN` in front of a query:

```sql
EXPLAIN SELECT * FROM menu WHERE id = 1;
```
```
+----+-------------+-------+------------+-------+---------------+---------+---------+-------+------+----------+-------+
| id | select_type | table | partitions | type  | possible_keys | key     | key_len | ref   | rows | filtered | Extra |
+----+-------------+-------+------------+-------+---------------+---------+---------+-------+------+----------+-------+
|  1 | SIMPLE      | menu  | NULL       | const | PRIMARY       | PRIMARY | 4       | const |    1 |   100.00 | NULL  |
+----+-------------+-------+------------+-------+---------------+---------+---------+-------+------+----------+-------+
```

`key = PRIMARY` and `rows = 1` mean MySQL jumps straight to the row using the primary key, without reading the others.

## 7. Back up, restore, reset

Back up the whole database to a file on your Mac:

```bash
docker compose exec -T mysql mysqldump -ucoffee -pcoffee --no-tablespaces coffee > backup.sql
```

`--no-tablespaces` is needed because the `coffee` user isn't allowed to read server-wide details. Without it you get `Access denied; you need (at least one of) the PROCESS privilege(s)`. The file is plain SQL (`CREATE TABLE`, then `INSERT`s), so you can open and read it.

Restore it. This replaces the `menu` table with what's in the file:

```bash
docker compose exec -T mysql mysql -ucoffee -pcoffee coffee < backup.sql
```

Start over with the original 8 items. This **deletes all data** and runs `init.sql` again:

```bash
docker compose down -v && docker compose up -d
```

## When something goes wrong

| You see | It means | Fix |
|---|---|---|
| `service "mysql" is not running` | The container is stopped | `docker compose up -d` |
| `ERROR 1045 (28000): Access denied for user 'coffee'` | Wrong user or password | Use `coffee` / `coffee`, or `root` / `rootpass` |
| `ERROR 1064 (42000): You have an error in your SQL syntax ... near 'SELEC 1'` | A typo. The `near '...'` part shows where MySQL got confused | Fix the text around that spot |
| The prompt shows `->` and nothing happens | MySQL is waiting for the `;` | Type `;` and press Enter |
| `ERROR 2002` / `Can't connect` (tool installed on your Mac) | Wrong host, or the container is down | Use `-h 127.0.0.1 -P 3306` and check `docker compose ps` |

## The same queries from Python

At the prompt you type values straight into the SQL: `WHERE category = 'tea'`. In Python, never do that with input from users. Pass values separately with `%s` placeholders, the way `app/main.py` does:

```python
run_query("SELECT * FROM menu WHERE category = %s", ("tea",))
```

The driver sends the value separately from the SQL, so text like `tea' OR '1'='1` is treated as a name, never as SQL. This is what protects against SQL injection.
