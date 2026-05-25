# frozen_string_literal: true

Rails.application.routes.draw do
  devise_for :users, skip: %i[sessions registrations passwords]
  # Health check
  get "up", to: "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      devise_scope :user do
        post "auth/login", to: "auth/sessions#create"
        delete "auth/logout", to: "auth/sessions#destroy"
        post "auth/register", to: "auth/registrations#create"
      end

      get "auth/me", to: "auth/me#show"
      patch "auth/me", to: "auth/me#update"

      resources :accounts, except: %i[new edit] do
        collection do
          post :preview
        end

        member do
          post :sync
        end
      end

      resources :transactions, only: %i[index show update]

      resources :categories, except: %i[new edit]

      resources :predictions, only: %i[index show] do
        collection do
          get :latest
          post :generate
        end
      end

      resources :reports, only: %i[index show create]

      resource :subscription, only: %i[show] do
        member do
          post :upgrade
          post :cancel
        end
      end

      namespace :admin do
        get 'dashboard', to: 'dashboard#show'

        resources :users, only: %i[index show update] do
          member do
            post :block
            post :unblock
          end
        end

        resources :categories, only: %i[index create update destroy] do
          collection do
            post :sync
          end
        end

        resources :ai_clients, except: %i[new edit] do
          member do
            post :activate
            post :test
          end
        end
      end

      post "webhooks/liqpay", to: "webhooks/liqpay#receive"
    end
  end
end
