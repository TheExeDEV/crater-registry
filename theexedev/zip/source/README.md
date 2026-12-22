# zip

ZIP archives, gzip and Deflate in SkidLang, written without other libraries.

```bash
crater add theexedev/zip
```

```skid
import zip

fn main()
{
	var writer = ZipWriter()
	assert(writer.add("notes/hello.txt", "hello" as []u8).is_ok())
	assert(writer.save("notes.zip").is_ok())

	let archive = ZipArchive.open("notes.zip").unwrap()
	print(archive.read("notes/hello.txt").unwrap()[..] as str)
	print(archive.extract_to("unpacked").unwrap())
}
```

- `add_files(directory)` packs a whole directory, `add_file(path, name)` one file.
- `extract_to` refuses names that lead out of the directory, such as `../a` or `C:/a`, before it writes anything. The unpacked files can have 1 GB in total, the second argument changes this.
- Every file is checked against its CRC-32.
- `compress` and `decompress` work with raw Deflate, `make_gzip` and `read_gzip` with gzip.
- Archives with a password, ZIP64 (over 4 GB or 65534 files) and other methods than Deflate are not supported.
- An archive is read into memory as a whole.
