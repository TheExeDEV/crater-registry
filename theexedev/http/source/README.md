# http

HTTP and HTTPS requests in SkidLang. The work is done by the web client of Windows (WinHTTP), so TLS, certificates and the system proxy work without setup.

```bash
crater add theexedev/http
```

```skid
import http

fn main()
{
	var request = HttpRequest.create("https://api.github.com/repos/TheExeDEV/Skidlang")
	request.set_header("Accept", "application/json")
	request.timeout = 10000
	match request.send()
	{
		Ok(response) => print("{response.status}: {response.get_text().len} bytes")
		Err(error) => print_error(error.message)
	}
}
```

- `http_get(url)` and `http_post(url, text)` are short forms. `http_post` sends JSON if no other type is given.
- An answer such as 404 is not an error, check `status` or `is_success()`. An error means that there was no answer.
- `timeout` is in milliseconds and applies to each step of a request, 30 seconds at first. `limit` is the largest answer in bytes, 256 MB at first.
- Up to 10 redirects are followed, `redirects = 0` turns this off. A redirect from HTTPS to HTTP is an error, and `Authorization` and `Cookie` are not sent to another site.
- Cookies are not kept. gzip and deflate answers are unpacked.
- `encode_url` prepares text for a part of an address.
- The certificate is always checked, there is no switch to turn it off.
