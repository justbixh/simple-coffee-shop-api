# Set up MySQL for the API

The API needs a MySQL 8.x server with a `coffee` database, a `coffee` user and a `menu` table. This page starts from the usual situation: **MySQL is installed on your machine, but you don't remember the root password.** It gets you a working root login first, then creates the database. If you do know the password, steps 1 and 2 take a minute. You only do all this once.

The main [README](README.md) has a one-command shortcut that does the same job for you. Everything after the database is identical either way.

## 1. Make sure the server is running

```bash
mysqladmin ping
```

`mysqld is alive` means it is (even an `Access denied` answer means it is). `Can't connect` means it isn't. Start it:

| Installed with | Start it with | Stop it with |
|---|---|---|
| Homebrew | `brew services start mysql` (or `mysql@8.4`, whichever you installed) | `brew services stop mysql` |
| The installer from mysql.com | System Settings → MySQL → Start MySQL Server | the same pane |
| Linux package | `sudo systemctl start mysql` | `sudo systemctl stop mysql` |

`mysql: command not found`? The server can be installed while the command isn't on your PATH. Homebrew's `mysql@8.4`, for example, needs `export PATH="/opt/homebrew/opt/mysql@8.4/bin:$PATH"` (add it to `~/.zshrc` to keep it).

## 2. Get a root login

```bash
mysql -uroot -p
```

| You see | Do this |
|---|---|
| A `mysql>` prompt | It works. Type `exit` and go to step 3. |
| `ERROR 1045 (28000): Access denied for user 'root'@'localhost'` | You forgot the password (or one was set that you don't know). Reset it, below. |
| `Can't connect` / `ERROR 2002` / `ERROR 2003` | The server isn't running. Back to step 1. |

Two quick things to try before resetting: just press Enter at the password prompt (Homebrew installs root with **no** password), and on Ubuntu or Debian try `sudo mysql` (root can often log in through the operating system, no password).

### Reset the forgotten root password

MySQL has an official way back in: restart the server with the permission checks switched off, set a new password, restart normally. While the checks are off anyone could log in, so the commands below also switch off networking. Only this computer can reach the server, and only for the minute this takes.

1. **Stop the server** (the "Stop it with" column above).

2. **Start it with the checks off.** This keeps running, so use a second terminal for the rest:

   ```bash
   mysqld_safe --skip-grant-tables --skip-networking
   ```

   (With the mysql.com installer or a Linux package, put `sudo` in front. The installer keeps its tools in `/usr/local/mysql/bin/`.)

3. **Set the new password**, in the second terminal. `FLUSH PRIVILEGES` has to come first, otherwise MySQL refuses with `ERROR 1290 ... running with the --skip-grant-tables option`:

   ```bash
   mysql -uroot
   ```

   ```sql
   FLUSH PRIVILEGES;
   ALTER USER 'root'@'localhost' IDENTIFIED BY 'pick-a-new-password';
   exit
   ```

4. **Shut that server down.** The checks are back on now, so it asks for the new password:

   ```bash
   mysqladmin -uroot -p shutdown
   ```

5. **Start it normally** (step 1 again) and log in with `mysql -uroot -p`. Save the new password in a password manager so you don't have to do this again.

## 3. Create the database and the user

```bash
mysql -uroot -p
```

```sql
CREATE DATABASE coffee CHARACTER SET utf8mb4;
CREATE USER 'coffee'@'localhost' IDENTIFIED BY 'coffee';
CREATE USER 'coffee'@'127.0.0.1' IDENTIFIED BY 'coffee';
GRANT ALL PRIVILEGES ON coffee.* TO 'coffee'@'localhost', 'coffee'@'127.0.0.1';
exit
```

The API gets its own user, not root, and that user can only touch the `coffee` database and only from this machine. There are two entries because MySQL tells connections apart by where they come from: the `mysql` command connects as `localhost`, and the API connects over the network as `127.0.0.1`.

## 4. Create the table and the 8 menu items

```bash
mysql -uroot -p coffee < init.sql
```

Check it, now as the new user (password `coffee`):

```bash
mysql -ucoffee -p coffee -e "SELECT COUNT(*) FROM menu"
```

You should see `8`.

## 5. Point the API at it

The defaults in `app/settings.py` match everything above, so with the steps as written there's nothing to do. If your server differs (another port, another user, your own password), say so in a `.env` file:

```bash
cp .env.example .env
```

and change the `DB_` lines, for example `DB_PORT=3307` or `DB_PASSWORD=your-password`.

## 6. Start the API

```bash
python3 -m venv .venv && source .venv/bin/activate && pip install -r requirements.txt
uvicorn app.main:app --reload --no-access-log
```

Open http://localhost:8000/docs, or follow "Try it" in the README. `pytest -q` runs the tests against the same database.

## Using the database from the command line

[DATABASE.md](DATABASE.md) shows every command as `docker compose exec mysql mysql ...`. Drop the `docker compose exec mysql` part and run the tool directly:

```bash
mysql -ucoffee -p coffee                                                 # a prompt
mysql -ucoffee -pcoffee coffee < my_queries.sql                          # run a file
mysqldump -ucoffee -pcoffee --no-tablespaces coffee > backup.sql         # back up
```

The SQL is the same. `SELECT @@datadir;` shows where MySQL keeps its files.

## Start over with the original 8 items

This **deletes all data** in the `coffee` database. The user and its permissions stay.

```bash
mysql -uroot -p -e "DROP DATABASE coffee; CREATE DATABASE coffee CHARACTER SET utf8mb4;"
mysql -uroot -p coffee < init.sql
```

## When something goes wrong

| You see | It means | Fix |
|---|---|---|
| `Can't connect to local MySQL server` / `ERROR 2003` | The server isn't running | Start it (step 1) |
| `ERROR 1045 (28000): Access denied for user 'coffee'` | The user doesn't exist, or the password is wrong | Run step 3 again, or fix `DB_PASSWORD` in `.env` |
| `ERROR 1007: Can't create database 'coffee'; database exists` | Step 3 already ran | Fine, skip that line |
| `ERROR 1050: Table 'menu' already exists` | Step 4 already ran | Fine, or start over (above) |
| `/health` returns 503 | The API can't reach MySQL | Check step 1, and the `DB_` values in `.env` |

## Before this runs anywhere real

The steps above use the password `coffee` because it's a throwaway local database. For a shared or live server:

1. Pick a real password: `ALTER USER 'coffee'@'127.0.0.1' IDENTIFIED BY '...';` (and the `localhost` one), then set `DB_PASSWORD` in `.env`. `.env` is git-ignored, so it never gets committed.
2. Give the API only what it uses. Once the table exists, it needs just `GRANT SELECT, INSERT, UPDATE, DELETE ON coffee.* TO ...` and not `ALL PRIVILEGES`. Keep an admin account for schema changes.
3. Keep MySQL off the public internet. The `localhost` and `127.0.0.1` users above already refuse any other machine, so only widen that on purpose.
