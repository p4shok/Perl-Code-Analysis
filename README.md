# Perl Static Analysis CGI + Docker

This version uses a single-file upload flow.

## What changed

- ZIP upload support was removed.
- The home page at `/` is now a real landing page.
- The analyzer form lets the user choose the main Perl file directly.
- No manual path entry is required.

## Run locally with Docker

```bash
docker compose up --build
```

Open:

```text
http://localhost:8080
```

## Notes

The web interface analyzes the uploaded main Perl file and any dependencies that can be resolved in the running environment.
