# Admin Operations

Promote an existing user to admin:

```bash
docker compose run --rm api bin/rails "admin:promote[user@example.com]"
```

Promote and unblock explicitly:

```bash
docker compose run --rm api bin/rails "admin:promote[user@example.com,true]"
```

The task refuses blank emails, fails when the user does not exist, and does not print secrets.
