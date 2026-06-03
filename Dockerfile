# Стадія 1 — збірка
FROM ruby:3.3-alpine AS builder

RUN apk add --no-cache build-base postgresql-dev git tzdata

WORKDIR /app
COPY Gemfile Gemfile.lock ./
RUN bundle config set --local without 'development test' \
  && bundle install --jobs 4 --retry 3

COPY . .

# Стадія 2 — мінімальний runtime-образ
FROM ruby:3.3-alpine AS runtime

RUN apk add --no-cache postgresql-client tzdata ttf-dejavu curl

WORKDIR /app

# Копіюємо лише те, що потрібно для запуску
COPY --from=builder /usr/local/bundle /usr/local/bundle
COPY --from=builder /app .

RUN adduser -D -u 1001 appuser && chown -R appuser /app
USER appuser

EXPOSE 3000
CMD ["bundle", "exec", "rails", "server", "-b", "0.0.0.0"]
