# payout-batch-scheduler-db

Owns every change to the `payout_batch` MySQL database, using Liquibase. The
[payout-batch-scheduler](https://github.com/Mckenzie1989/payout-batch-scheduler) app
only reads and writes rows; it never creates or alters anything. **Run this project first**, then the app.

```powershell
cd payout-batch-scheduler-db
$env:PAYOUT_DB_USERNAME = "root"
$env:PAYOUT_DB_PASSWORD = "<your MySQL password>"
mvn
```

`mvn` creates the `payout_batch` database if it is missing, then runs each change that has not run there
yet. Running it again does nothing. `PAYOUT_DB_HOST` and `PAYOUT_DB_PORT` default to `localhost` and `3306`.

| Command | What it does |
|---|---|
| `mvn` | Apply new changes |
| `mvn liquibase:status` | List changes that have not run yet |
| `mvn liquibase:updateSQL` | Write the SQL to `target/liquibase/migrate.sql` without applying it |
| `mvn "-Ddb.contexts=prod"` | Apply changes without the demo payouts |

`status` and `updateSQL` still create an empty `payout_batch` database and Liquibase's own tables if they are missing.

## Add a change

Add a file to `src/main/resources/db/changelog/changes/` starting with the next number, for example
`005-add-payout-priority.sql`:

```sql
--liquibase formatted sql

--changeset your-name:add-payout-priority
ALTER TABLE payouts ADD COLUMN priority INT NOT NULL DEFAULT 0;
```

Then run `mvn`.

- **Never edit, rename or move a file that has already run.** Liquibase stores a checksum and refuses
  an edited change. Add a new file instead.
- Put one statement in each changeset. MySQL cannot undo a half-finished set of table changes.
- For demo rows, add `context:demo` to the `--changeset` line.

Liquibase records what has run in the `DATABASECHANGELOG` table. Tables that existed before this
project are marked `MARK_RAN` there: they were found and left as they were.

## Replay the payout demo

Run `manual/reset-payout-demo.sql` by hand when no batch is running. It deletes the demo's batch
history and makes the payouts payable again. Liquibase never runs it.
