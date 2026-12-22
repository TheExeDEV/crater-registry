# args

Command line arguments for SkidLang: flags, options with values, positional arguments and a help text.

```bash
crater add theexedev/args
```

```skid
import args

fn main()
{
	var parser = Parser.create("pack", "Packs a folder into one file.")
	parser.add_argument("folder", "What to pack")
	parser.add_option("level", "l", "From 1 to 9")
	parser.add_flag("verbose", "v", "Show every file")

	let result = parser.parse(get_arguments())
	if let error = result.get_error()
	{
		print_error(error.message)
		exit(1)
	}

	let found = result.unwrap()
	if found.has("help")
	{
		print(parser.get_help())
		return
	}

	print("{found.get("folder").unwrap()} {found.get_int("level", 6).unwrap_or(6)} {found.has("verbose")}")
}
```

- `--level 7`, `--level=7`, `-l 7`, `-l7` and `-l=7` mean the same. Short flags can be joined, as in `-vq`.
- Everything after `--` is an argument, and so are negative numbers.
- `--help` and `-h` are always there. With them nothing is required.
- `get` returns the last value of an option, `get_all` returns every value.
- `parse` returns an error for unknown options, missing values and extra arguments.
