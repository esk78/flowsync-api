# Repository Guidelines

## Project Structure & Module Organization

This is a Rails 8.1 API application on Ruby 3.3. Core code lives in `app/`: REST controllers in `app/controllers/api/v1`, admin REST controllers in `app/controllers/api/v1/admin`, models in `app/models`, serializers in `app/serializers/api/v1`, Pundit policies in `app/policies`, jobs in `app/jobs`, and service objects in `app/services`. Admin services use the `Admin::` namespace under `app/services/admin`. Database files are in `db/`. Configuration is in `config/`, including Sidekiq at `config/sidekiq.yml`. Tests live in `spec/`, with factories in `spec/factories` and shared helpers in `spec/support`.

## Build, Test, and Development Commands

- `docker compose build` or `make build`: build the application images.
- `docker compose up` or `make up`: run the API stack locally.
- `make down`: stop Docker services.
- `make console`: open a Rails console inside the `api` container.
- `docker compose exec api bundle exec rails db:create db:migrate db:seed`: prepare the database.
- `make migrate` / `make seed`: run database tasks after containers are up.
- `make test`: run RSpec in the `api` container with `RAILS_ENV=test`.
- `make test-command RSPEC_ARGS="spec/path/to_spec.rb"`: run focused RSpec files in Docker.
- `make lint`: run RuboCop in Docker.
- `docker compose run --rm api bin/brakeman --no-pager` and `docker compose run --rm api bin/bundler-audit`: run security checks used by CI.

## Coding Style & Naming Conventions

Follow standard Rails naming: singular models such as `Transaction`, plural controllers such as `TransactionsController`, and service classes ending in `Service`. Keep public API code under `Api::V1` and admin API code under `Api::V1::Admin`. Use two-space indentation. RuboCop inherits `rubocop-rails-omakase`, targets Ruby 3.3, and allows both quote styles. Prefer service objects for external APIs, payments, predictions, admin statistics, and reports.

## Testing Guidelines

RSpec is the test framework. Place request specs under `spec/requests/api/v1`, admin request specs under `spec/requests/api/v1/admin`, model specs under `spec/models`, service specs under `spec/services`, policy specs under `spec/policies`, and FactoryBot definitions in `spec/factories`. Name files with the `_spec.rb` suffix. Use `spec/support` helpers for authentication, JSON parsing, database cleaning, and Shoulda Matchers. For API changes, cover status codes, response shape, authorization, and important side effects. For admin endpoints, cover authentication, non-admin access, blocked admins, and direct Pundit policy behavior when controller-level admin guards would otherwise hide policy mistakes.

## Planning Guidelines

When planning non-trivial implementation work, use review subagents to critique the plan before execution. Have them look for missed requirements, risk areas, integration concerns, and necessary tests.
When executing an implementation plan, create a new Git branch before making code changes.

## Commit & Pull Request Guidelines

The current Git history uses short, lowercase summaries such as `small fixes`; keep messages concise and imperative when possible. Pull requests should describe the change, list test commands run, mention migrations or new environment variables, and link related issues. Include sample requests/responses for API behavior changes.

## Security & Configuration Tips

Copy environment settings from `.env.example` when available and keep secrets out of Git. Use Rails credentials for encrypted values; initialize encryption keys with `docker compose run --rm api bin/rails db:encryption:init`. Be careful with bank integrations, JWT denylist behavior, LiqPay webhooks, Sentry, and AI client configuration because they touch authentication, payment, external services, or encrypted credentials. Admin serializers must not expose raw secrets; only include safe, intentional fields such as masked keys when an endpoint explicitly requires them.
