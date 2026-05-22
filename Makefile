up:
	docker compose up

down:
	docker compose down

build:
	docker compose build --no-cache

console:
	docker compose exec api bundle exec rails console

migrate:
	docker compose exec api bundle exec rails db:migrate

seed:
	docker compose exec api bundle exec rails db:seed

test:
	docker compose run --rm tests

test-shell:
	docker compose run --rm tests sh

test-command:
	docker compose run --rm tests sh -c "bundle exec rails db:prepare && bundle exec rspec $(RSPEC_ARGS)"

lint:
	docker compose run --rm api bundle exec rubocop --parallel

smoke:
	docker compose up -d
	@echo "Waiting for Rails to boot..."
	@sleep 20
	@curl -sf http://localhost:3000/up \
	  && echo " API smoke test PASSED" \
	  || echo " API smoke test FAILED"
	docker compose down
