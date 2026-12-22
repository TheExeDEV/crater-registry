# crypto

Hashes, signatures, passwords and encryption in SkidLang. The work is done by the cryptography of Windows (CNG).

```bash
crater add theexedev/crypto
```

```skid
import crypto

fn main()
{
	print(hash_text("hello"))
	let saved = hash_password("open sesame")
	assert(check_password("open sesame", saved))

	let key = make_key()
	let secret = encrypt(key, "for your eyes only" as []u8).unwrap()
	print(decrypt(key, secret).unwrap()[..] as str)
}
```

- `make_hash`, `hash_text` and `make_signature` (HMAC) use SHA-256. `HashKind` also has `Sha384`, `Sha512`, and `Md5` and `Sha1` for old formats only, they are not safe.
- `Hasher` takes the data in parts.
- `hash_password` uses PBKDF2 with SHA-256, 600000 rounds and a random salt. Keep the text it returns and give it to `check_password`.
- `encrypt` uses AES-256-GCM. The result is the random nonce, the data and the tag. `decrypt` returns an error when a single bit was changed. The last argument is data that is checked but not hidden.
- A key has 32 random bytes from `make_key`. Use `derive_key` to make one from a password. Do not encrypt more than 4 billion messages with one key.
- Compare secrets with `is_same`, it takes the same time for every answer.
- `to_hex`, `from_hex`, `to_base64` and `from_base64` convert bytes to text and back.
