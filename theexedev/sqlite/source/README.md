# sqlite

SQLite databases in SkidLang. The package uses `winsqlite3.dll`, which is a part of Windows 10 and 11, so there is nothing to install.

```bash
crater add theexedev/sqlite
```

```skid
import sqlite

fn main()
{
	let database = Database.open_memory().unwrap()
	assert(database.run("CREATE TABLE Users (name TEXT, age INTEGER)").is_ok())
	assert(database.run("INSERT INTO Users VALUES (?, ?)", [SqlValue.from("Ann"), SqlValue.Integer(30)]).is_ok())
	for row in database.query("SELECT * FROM Users WHERE age > ?", [SqlValue.Integer(18)]).unwrap()
	{
		print("{row.get("name").to_string()} is {row.get("age").to_string()}")
	}
}
```

- `Database.open(path)` creates the file if there is none. `open_read_only` does not.
- Give values through `?` and never put them into the SQL text. This keeps the database safe from SQL injection.
- `run` returns the number of changed rows, `query` all rows, `query_one` the first row or nothing. `run_script` runs several statements.
- `row.get(name)` returns `null` when there is no such column. `get_integer`, `get_real` and `get_text` return nothing when the value has another type.
- `run_transaction` undoes everything when its function returns an error.
- Use one `Database` for each thread.
