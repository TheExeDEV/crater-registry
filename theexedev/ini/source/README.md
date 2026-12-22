# ini

Read, change and write INI files in SkidLang.

```bash
crater add theexedev/ini
```

```skid
import ini

fn main()
{
	var settings = Ini.parse("[Window]\ntitle = Game\nwidth = 800").unwrap()
	print(settings.get("Window", "title").unwrap_or("Untitled"))
	assert(settings.set("Window", "width", "1024").is_ok())
	print(settings.to_string())
}
```

- Names before the first section belong to the section `""`.
- Lines that start with `;` or `#` are comments. They are not kept when the file is written again.
- Quotes around a value keep its spaces. There are no escapes, so `C:\new` stays as it is.
- A repeated section is joined with the first one, and the last value of a repeated name wins. Names are case sensitive.
- `set` returns an error for names and values that would break the file, such as a value with several lines.
