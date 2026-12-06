# Database installation

These scripts install the 13-table clean schema and its database objects into
`FreelanceDB`.

## Clean installation

Run the scripts in this order from a SQL Server account that can create a
database and its objects:

1. `schema.sql` — creates the database if absent, then creates the tables and
   constraints.
2. `functions.sql` — creates the freelancer rating and earnings functions.
3. `views.sql` — creates views that use those functions.
4. `triggers.sql` — creates payment and review validation triggers.
5. `procedures.sql` — creates proposal acceptance and payment procedures.
6. `indexes.sql` — validates existing rows and adds integrity and search
   indexes.
7. `verify_schema.sql` — performs read-only checks for the table count and
   profile-to-user constraints.

For example, from PowerShell with `sqlcmd` configured for the intended SQL
Server, run each script separately:

```powershell
sqlcmd -S <server> -E -b -i database/schema.sql
sqlcmd -S <server> -E -b -i database/functions.sql
sqlcmd -S <server> -E -b -i database/views.sql
sqlcmd -S <server> -E -b -i database/triggers.sql
sqlcmd -S <server> -E -b -i database/procedures.sql
sqlcmd -S <server> -E -b -i database/indexes.sql
sqlcmd -S <server> -E -b -i database/verify_schema.sql
```

Use the appropriate authenticated `sqlcmd` options for your environment in
place of `-E` when Windows authentication is not configured. Do not put
passwords in shell history or source files.

## Safety and existing databases

`schema.sql` creates `FreelanceDB` only when it does not exist. Before making
tables, it checks for existing user tables and stops with an error if any are
found. Rerunning it after installation therefore stops before changing any
objects or rows. It does not drop or reset a database. Never use the clean
installation scripts to upgrade an existing database; review and apply a
separate migration for an existing installation.

The advanced scripts use `CREATE OR ALTER` and the index script checks for its
indexes before creating them. They should be run only after a successful clean
schema install. The index script may stop if existing data violates the
uniqueness rules it enforces.
