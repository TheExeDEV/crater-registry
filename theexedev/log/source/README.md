# log

Log messages to the console and to a file in SkidLang.

```bash
crater add theexedev/log
```

```skid
import log

fn main()
{
	var logger = Logger.create(Level.Debug)
	assert(logger.set_file("app.log", 1048576).is_ok())
	logger.info("started")
	logger.warning("the disk is almost full")
}
```

- A line looks like `2026-12-22 14:05:09.120 INFO  started`, in local time.
- Messages below `level` are skipped. The order is `Debug`, `Info`, `Warning`, `Error`.
- Warnings and errors go to the error output. `is_quiet` turns the console off.
- The second argument of `set_file` is the largest size of the file in bytes. A full file is renamed to `app.log.old` and a new one is started. Without it the file grows forever.
- The next lines of a message are indented, so text from a user cannot look like a separate entry.
- One logger is not meant for several threads at once, put it in a `Mutex`.
