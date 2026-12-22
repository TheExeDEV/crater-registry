# regex

Regular expressions in SkidLang. The time grows only with the length of the text and the pattern, so no pattern can hang a program.

```bash
crater add theexedev/regex
```

```skid
import regex

fn main()
{
	let dates = Regex.create("(?<year>\\d\{4\})-(?<month>\\d\\d)").unwrap()
	let found = dates.find("released on 2026-12-22").unwrap()
	print(found.get("year").unwrap())
	print(dates.replace("2026-12 and 2027-01", "$\{month\}/$\{year\}"))
	print(Regex.create("\\s*,\\s*").unwrap().split("a , b,c").join("|"))
}
```

| Pattern | Meaning |
|---|---|
| `.` | Any character but a new line |
| `[a-z]`, `[^a-z]` | One of the characters, none of them |
| `\d`, `\w`, `\s` | A digit, a letter or digit or `_`, a space. `\D`, `\W` and `\S` are the opposite |
| `^`, `$`, `\b`, `\B` | Start, end, edge of a word, not an edge |
| `a*`, `a+`, `a?`, `a{2,5}` | Repeats, as many as possible. A `?` after them means as few as possible |
| `(a)`, `(?<name>a)`, `(?:a)` | A group, a group with a name, a group that is not kept |
| `a\|b` | One or the other, the first that fits |
| `(?ims)` | At the start of the pattern: any case, `^` and `$` at every line, `.` also for new lines |

- In SkidLang text `\` is written as `\\`, `{` as `\{` and `}` as `\}`.
- Text is read as UTF-8, positions are in bytes. `\d`, `\w`, `\s` and `\b` know only ASCII. Any case works for Latin, Greek, Cyrillic and Armenian letters.
- `replace` puts groups in place of `$1`, `${name}` and `$0`, and `$` in place of `$$`. `replace_with` takes a function.
- References to groups in a pattern and `(?=`, `(?!`, `(?<=` are not supported, they would make the search slow.
- `escape_regex` prepares text from a user for a pattern.
