# csv

Read and write CSV tables in SkidLang.

```bash
crater add theexedev/csv
```

```skid
import csv

fn main()
{
	var table = Table.parse("name,age\nAnn,30").unwrap()
	print(table.get(0, "name").unwrap())
	assert(table.add(["Bob", "41"]).is_ok())
	print(table.to_string())
}
```

- `Table` has a header row, and every row must have as many cells as the header. `parse_rows` and `write_rows` work with rows of any length.
- Cells in quotes can hold separators, quotes and several lines, as described in RFC 4180.
- Another separator is the second argument: `Table.parse(text, ';')`.
- Empty lines are skipped. A row with one empty cell is written as `""`.
- Cells are written as they are. If a table with text from strangers will be opened in a spreadsheet program, check cells that start with `=`, `+`, `-` or `@` yourself.
