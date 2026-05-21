# Test Coverage Audit Design

## Context

FlowSync API is a Rails 7.2 JSON API with RSpec request specs for several core API resources. Existing specs cover authentication, accounts, categories, predictions, subscriptions, transactions, and one transaction model spec.

There is no current SimpleCov setup in `Gemfile`, `spec/spec_helper.rb`, or `spec/rails_helper.rb`. The audit should therefore focus on meaningful test coverage and missing risk scenarios rather than a numeric line coverage percentage.

Relevant areas:

- `app/controllers/api/v1`
- `app/models`
- `app/services`
- `app/jobs`
- `app/policies`
- `spec/requests/api/v1`
- `spec/models`
- `spec/support`

## Goal

Produce a test coverage quality audit with a concrete backlog of recommended specs. The output should identify what is already covered, what important behavior is missing, why each gap matters, and which specs should be added first.

This phase should not change application code, test code, or test tooling. It may create a documentation artifact for the audit report. The work is an assessment and planning artifact for improving test coverage.

## Audit Scope

Review the project by domain rather than by line count:

- Authentication and JWT lifecycle
- Accounts and bank sync entry points
- Transactions and categories
- Subscriptions and payment flow
- LiqPay webhook processing
- Predictions and AI jobs/services
- Reports and report generation
- Authorization policies and tenant isolation
- Background jobs
- Serializers and response shape where user-facing API contracts depend on them

For each domain, record:

- Existing spec coverage
- Missing scenarios
- Risk if the behavior regresses
- Recommended spec files
- Priority: `P0`, `P1`, or `P2`

## Prioritization

Use these priorities:

- `P0`: authentication, authorization, payments, webhooks, tenant isolation, and destructive or money-related side effects.
- `P1`: important API workflows, background jobs, external API/service behavior, and report or prediction generation.
- `P2`: lower-risk validations, serializer-only shape checks, and edge cases that are useful but not blocking.

The backlog should prefer request specs for API contracts, service specs for external integrations and business logic, job specs for enqueue/perform behavior, and policy specs where authorization rules are complex or security-sensitive.

## Output

Create a concise audit report at `docs/test-coverage-audit.md` with:

1. A summary of the current test suite.
2. A coverage matrix grouped by domain.
3. A prioritized backlog of spec files and scenarios.
4. Notes on any test infrastructure gaps that should be handled later.

Each backlog item must include:

- `priority`: `P0`, `P1`, or `P2`.
- `domain`: the product or technical area affected.
- `recommended_spec_file`: the spec path to create or update.
- `scenarios`: the concrete behaviors to cover.
- `risk`: what can regress if the scenarios remain untested.
- `dependencies/notes`: setup requirements, external stubs, factories, or sequencing notes.

SimpleCov may be mentioned only as a later infrastructure note. It should not be part of the current audit implementation task.

The report should be actionable enough that a follow-up implementation plan can turn it directly into test-writing tasks.

## Validation

Use static inspection of the repository and, if needed, focused RSpec runs to confirm assumptions about existing specs. Do not require adding SimpleCov for this audit.

Recommended verification commands:

```bash
make test
```

```bash
docker compose run --rm -e RAILS_ENV=test api bundle exec rspec --format documentation
```

If the full suite cannot run locally because Docker services or dependencies are unavailable, note that limitation in the audit.
