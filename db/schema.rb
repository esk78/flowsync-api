# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.2].define(version: 11) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pgcrypto"
  enable_extension "plpgsql"

  create_table "accounts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.string "name", null: false
    t.string "bank_slug", null: false
    t.integer "currency", default: 0, null: false
    t.decimal "balance", precision: 15, scale: 2, default: "0.0", null: false
    t.text "access_token", null: false
    t.datetime "synced_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "external_account_id", null: false
    t.string "external_account_label"
    t.string "external_account_mask"
    t.string "external_account_iban"
    t.string "external_account_owner"
    t.index ["user_id", "bank_slug", "external_account_id"], name: "index_accounts_on_user_bank_external_account", unique: true
    t.index ["user_id"], name: "index_accounts_on_user_id"
  end

  create_table "ai_clients", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.integer "provider", null: false
    t.string "model", null: false
    t.string "base_url"
    t.text "api_key", null: false
    t.boolean "enabled", default: true, null: false
    t.boolean "active", default: false, null: false
    t.integer "max_tokens", default: 1024, null: false
    t.decimal "temperature", precision: 3, scale: 2, default: "0.2", null: false
    t.integer "timeout_seconds", default: 30, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_ai_clients_on_single_active", unique: true, where: "(active = true)"
    t.index ["provider"], name: "index_ai_clients_on_provider"
    t.check_constraint "NOT (active = true AND enabled = false)", name: "ai_clients_active_requires_enabled"
  end

  create_table "categories", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id"
    t.string "name", null: false
    t.string "icon"
    t.string "color"
    t.integer "kind", default: 0, null: false
    t.boolean "is_system", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "slug", null: false
    t.index "lower((name)::text), user_id", name: "index_categories_on_lower_name_and_user_id", unique: true
    t.index ["is_system"], name: "index_categories_on_is_system"
    t.index ["slug"], name: "index_categories_on_template_slug", unique: true, where: "(user_id IS NULL)"
    t.index ["user_id", "slug"], name: "index_categories_on_user_id_and_slug", unique: true, where: "(user_id IS NOT NULL)"
    t.index ["user_id"], name: "index_categories_on_user_id"
  end

  create_table "jwt_denylists", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "jti", null: false
    t.datetime "exp", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["exp"], name: "index_jwt_denylists_on_exp"
    t.index ["jti"], name: "index_jwt_denylists_on_jti"
  end

  create_table "predictions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.date "predicted_for", null: false
    t.decimal "projected_balance", precision: 15, scale: 2
    t.decimal "risk_score", precision: 4, scale: 3
    t.integer "status", default: 3, null: false
    t.jsonb "factors", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "created_at"], name: "index_predictions_on_user_id_and_created_at"
    t.index ["user_id", "predicted_for"], name: "index_predictions_on_user_id_and_predicted_for"
    t.index ["user_id"], name: "index_predictions_on_user_id"
  end

  create_table "reports", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.integer "report_type", null: false
    t.integer "format", default: 0, null: false
    t.integer "status", default: 0, null: false
    t.date "period_start", null: false
    t.date "period_end", null: false
    t.string "file_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "created_at"], name: "index_reports_on_user_id_and_created_at"
    t.index ["user_id"], name: "index_reports_on_user_id"
  end

  create_table "subscriptions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.integer "plan", default: 0, null: false
    t.integer "status", default: 0, null: false
    t.datetime "current_period_end"
    t.boolean "cancel_at_period_end", default: false, null: false
    t.string "liqpay_order_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["liqpay_order_id"], name: "index_subscriptions_on_liqpay_order_id"
    t.index ["user_id"], name: "index_subscriptions_on_user_id", unique: true
  end

  create_table "transactions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "account_id", null: false
    t.uuid "category_id"
    t.decimal "amount", precision: 15, scale: 2, null: false
    t.integer "currency", default: 0, null: false
    t.integer "direction", default: 1, null: false
    t.integer "status", default: 1, null: false
    t.string "description"
    t.date "occurred_on", null: false
    t.string "external_id"
    t.jsonb "raw_data", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "direction", "status", "occurred_on"], name: "index_transactions_on_account_direction_status_date"
    t.index ["account_id", "external_id"], name: "index_transactions_on_account_id_and_external_id", unique: true, where: "(external_id IS NOT NULL)"
    t.index ["account_id", "occurred_on"], name: "index_transactions_on_account_id_and_occurred_on"
    t.index ["account_id"], name: "index_transactions_on_account_id"
    t.index ["category_id"], name: "index_transactions_on_category_id"
  end

  create_table "users", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.string "full_name", null: false
    t.string "phone"
    t.integer "plan", default: 0, null: false
    t.datetime "confirmed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "role", default: 0, null: false
    t.datetime "blocked_at"
    t.index ["blocked_at"], name: "index_users_on_blocked_at"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["role"], name: "index_users_on_role"
  end

  add_foreign_key "accounts", "users"
  add_foreign_key "categories", "users"
  add_foreign_key "predictions", "users"
  add_foreign_key "reports", "users"
  add_foreign_key "subscriptions", "users"
  add_foreign_key "transactions", "accounts"
  add_foreign_key "transactions", "categories"
end
