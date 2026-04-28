# Clone and setup
git clone git@github.com:your-org/flowsync-api.git
cd flowsync-api

# Copy env and fill in values
cp .env.example .env.development

# Install gems
bundle install

# Setup DB encryption keys (one-time, add output to credentials)
bin/rails db:encryption:init

# Edit credentials
EDITOR='code --wait' bin/rails credentials:edit

# Create DB, run migrations, seed
bin/rails db:create db:migrate db:seed

# Run tests
bundle exec rspec

# Start server + Sidekiq (via Docker)
docker compose up