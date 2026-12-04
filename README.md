# Football League Management System

**Student:** Endrit Morina · Software Engineering · Cactus Education 2026–2027 · Final Project, Phase 1

A regional football league keeps its fixtures, results, squads and cards in Excel files and chat messages, so the league table is calculated by hand and mistakes are common. This project is a console application (Phase 2, Java) on top of a SQL Server database (Phase 1) that stores seasons, teams, stadiums, players, squad registrations, matches, goals and cards. It enforces the league's rules (unique shirt numbers, one active club per player per season, a team cannot play itself) and calculates the league table, top scorers and suspension list automatically.

## Repository

```
README.md
docs/Phase1_Endrit_Morina.docx   requirements (A1–A6) and database design (B1–B3)
db/01_schema.sql                 database, tables and constraints
db/02_seed.sql                   sample data
db/03_logic.sql                  views, procedures, report queries, example calls
```

## How to create the database

Requirements: Microsoft SQL Server 2016 SP1 or newer, and SQL Server Management Studio (SSMS) or `sqlcmd`.

1. Open SSMS and connect to your SQL Server instance.
2. Open and run `db/01_schema.sql` (F5). It drops and recreates the `FootballLeague` database, so you can run it again at any time.
3. Open and run `db/02_seed.sql`. The last result shows how many rows are in each table.
4. Open and run `db/03_logic.sql`. It creates the views and procedures, runs the 5 report queries and the example `EXEC` calls.
   One call (the transfer with shirt number 9) is **expected to fail** with error 50014. This shows the rollback works.

With `sqlcmd` (run from the repository folder):

```
sqlcmd -S localhost -E -I -i db/01_schema.sql
sqlcmd -S localhost -E -I -i db/02_seed.sql
sqlcmd -S localhost -E -I -i db/03_logic.sql
```

`-E` uses Windows authentication. `-I` turns on QUOTED_IDENTIFIER, which the filtered indexes need.
