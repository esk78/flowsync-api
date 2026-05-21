# Devise Auth Registration Design

## Context

FlowSync API is a Rails 7.2 JSON API using Devise and devise-jwt. It exposes custom auth routes under `/api/v1/auth` instead of default Devise session and registration routes. The current behavior must be checked with request specs before changing implementation.

Relevant files:

- `config/routes.rb`
- `config/initializers/01_devise.rb`
- `app/controllers/api/v1/auth/registrations_controller.rb`
- `app/controllers/api/v1/auth/sessions_controller.rb`
- `app/controllers/api/v1/auth/me_controller.rb`
- `spec/support/auth_helpers.rb`

## Goal

Add request-level coverage for registration and authentication. If the specs prove JWT registration or login behavior is broken, fix the smallest relevant Devise JWT configuration or controller behavior while preserving existing API routes.

## API Contract

`POST /api/v1/auth/register` accepts:

```json
{ "user": { "full_name": "Jane Doe", "email": "jane@example.com", "password": "Password1!", "phone": "+380991234567" } }
```

On success, it returns `201`, serialized user data, and a nonblank JWT at `meta.token`. It also creates the normal user side effects, including subscription and default categories. On validation failure, it returns `422` using the existing error response format.

`POST /api/v1/auth/login` accepts email and password. Valid credentials return `200`, serialized user data, and `meta.token`. Invalid credentials return JSON `401`, not HTML or redirects.

`DELETE /api/v1/auth/logout` with a bearer token returns `204` and revokes the JWT. The same token should no longer authenticate `GET /api/v1/auth/me`.

`GET /api/v1/auth/me` returns the current serialized user with a valid bearer token and `401` without one.

## Approach

Keep the existing custom controllers and routes. Add `spec/requests/api/v1/auth_spec.rb` to exercise registration, login, logout, and `me` through HTTP.

If registration does not return a token, first prefer updating `config/initializers/01_devise.rb` so devise-jwt dispatches on both `POST /api/v1/auth/login` and `POST /api/v1/auth/register`. If dispatch still does not fire for the custom registration controller, add a narrow controller-level token issue using Devise JWT APIs.

If failed login returns a non-JSON response, add the smallest JSON failure handling compatible with the existing API response style.

## Testing

Run focused specs through Docker Compose:

```bash
docker compose run --rm -e RAILS_ENV=test api bundle exec rspec spec/requests/api/v1/auth_spec.rb --format documentation
```

Run the suite with:

```bash
make test
```

No route renames, broad Devise refactors, or unrelated authentication changes are in scope.
