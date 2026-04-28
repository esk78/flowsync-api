# frozen_string_literal: true

Rails.application.routes.draw do
  # Health check — Railway / load balancer uses this endpoint
  get "up", to: "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do

      # ── Autentification (Devise + JWT) ──────────────────────────
      devise_for :users,
        path: "",
        path_names: {
          sign_in:  "auth/login",
          sign_out: "auth/logout",
          registration: "auth/register"
        },
        controllers: {
          sessions:      "api/v1/auth/sessions",
          registrations: "api/v1/auth/registrations"
        }

      # ── Current user ────────────────────────────────────
      get  "auth/me", to: "auth/me#show"
      patch "auth/me", to: "auth/me#update"

      # ── Bank accounts ─────────────────────────────────────
      resources :accounts, except: %i[new edit] do
        member do
          post :sync        # POST /api/v1/accounts/:id/sync
        end
      end

      # ── Transactions ─────────────────────────────────────────────
      resources :transactions, only: %i[index show update]

      # ── Categories ──────────────────────────────────────────────
      resources :categories, except: %i[new edit]

      # ── AI-predictions ────────────────────────────────────────────
      resources :predictions, only: %i[index show] do
        collection do
          get  :latest      # GET  /api/v1/predictions/latest
          post :generate    # POST /api/v1/predictions/generate
        end
      end

      # ── Reports ──────────────────────────────────────────────────
      resources :reports, only: %i[index show create]

      # ── Subscribtion  ─────────────
      resource :subscription, only: %i[show] do
        member do
          post :upgrade     # POST /api/v1/subscription/upgrade
          post :cancel      # POST /api/v1/subscription/cancel
        end
      end

      # ── Webhook from LiqPay (without auth) ────────────────
      post "webhooks/liqpay", to: "webhooks/liqpay#receive"
    end
  end
end
