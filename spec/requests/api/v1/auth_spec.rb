# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Auth', type: :request do
  let(:json_headers) { { 'ACCEPT' => 'application/json' } }

  describe 'POST /api/v1/auth/register' do
    let!(:system_category) do
      Category.create!(
        name:      'Salary',
        icon:      'wallet',
        color:     '#1D9E75',
        kind:      :income,
        is_system: true
      )
    end

    let(:valid_params) do
      {
        user: {
          full_name: 'Jane Doe',
          email:     'jane@example.com',
          password:  'Password1!',
          phone:     '+380991234567'
        }
      }
    end

    it 'creates a user, returns serialized data, and includes a JWT' do
      expect {
        post '/api/v1/auth/register', params: valid_params, headers: json_headers
      }.to change(User, :count).by(1)
        .and change(Subscription, :count).by(1)
        .and change { Category.where(user_id: nil).count }.by(0)
        .and change { Category.where.not(user_id: nil).count }.by(1)

      expect(response).to have_http_status(:created)
      expect(json_data[:data][:type]).to eq('user')
      expect(json_data[:data][:attributes]).to include(
        full_name: 'Jane Doe',
        email:     'jane@example.com',
        phone:     '+380991234567',
        plan:      'free'
      )
      expect(json_meta[:token]).to be_present

      user = User.find_by!(email: 'jane@example.com')
      expect(user.subscription).to be_present
      expect(user.categories.pluck(:name)).to contain_exactly(system_category.name)
    end

    it 'returns 422 with the existing error format when validation fails' do
      post '/api/v1/auth/register',
           params:  { user: valid_params[:user].merge(email: '', full_name: '') },
           headers: json_headers

      expect(response).to have_http_status(:unprocessable_content)
      expect(json_errors).to include(
        hash_including(status: '422', title: 'Unprocessable entity', detail: include('email'))
      )
      expect(json_errors).to include(
        hash_including(status: '422', title: 'Unprocessable entity', detail: include('full_name'))
      )
    end
  end

  describe 'POST /api/v1/auth/login' do
    let!(:user) { create(:user, email: 'jane@example.com', password: 'Password1!') }

    it 'returns serialized data and a JWT for valid credentials' do
      post '/api/v1/auth/login',
           params:  { user: { email: user.email, password: 'Password1!' } },
           headers: json_headers

      expect(response).to have_http_status(:ok)
      expect(json_data[:data][:type]).to eq('user')
      expect(json_data[:data][:attributes]).to include(email: user.email)
      expect(json_meta[:token]).to be_present
    end

    it 'returns a JSON 401 for invalid credentials' do
      post '/api/v1/auth/login',
           params:  { user: { email: user.email, password: 'wrong-password' } },
           headers: json_headers

      expect(response).to have_http_status(:unauthorized)
      expect(response.media_type).to eq('application/json')
      expect(json_body).to be_present
    end

    it 'does not issue a JWT when a blocked user logs in' do
      user.update!(blocked_at: Time.current)

      post '/api/v1/auth/login',
           params:  { user: { email: user.email, password: 'Password1!' } },
           headers: json_headers

      expect(response).to have_http_status(:unauthorized)
      expect(json_body.dig(:meta, :token)).to be_nil
    end
  end

  describe 'GET /api/v1/auth/me' do
    let(:user) { create(:user) }

    it 'returns the current user with a valid bearer token' do
      get '/api/v1/auth/me', headers: json_headers.merge(auth_headers(user))

      expect(response).to have_http_status(:ok)
      expect(json_data[:data][:type]).to eq('user')
      expect(json_data[:data][:attributes]).to include(email: user.email)
    end

    it 'returns 401 without a bearer token' do
      get '/api/v1/auth/me', headers: json_headers

      expect(response).to have_http_status(:unauthorized)
    end

    it 'returns 403 when an already-authenticated user becomes blocked' do
      token_headers = auth_headers(user)
      user.update!(blocked_at: Time.current)

      get '/api/v1/auth/me', headers: json_headers.merge(token_headers)

      expect(response).to have_http_status(:forbidden)
      expect(json_errors.first[:detail]).to include('blocked')
    end
  end

  describe 'DELETE /api/v1/auth/logout' do
    let!(:user) { create(:user, email: 'jane@example.com', password: 'Password1!') }

    it 'revokes the bearer token' do
      post '/api/v1/auth/login',
           params:  { user: { email: user.email, password: 'Password1!' } },
           headers: json_headers

      token = json_meta[:token]
      auth = json_headers.merge('Authorization' => "Bearer #{token}")

      delete '/api/v1/auth/logout', headers: auth
      expect(response).to have_http_status(:no_content)

      get '/api/v1/auth/me', headers: auth
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'PATCH /api/v1/auth/me' do
    let(:user) { create(:user, full_name: 'Old Name', phone: '+380991111111', plan: :free) }

    it 'updates full_name and phone' do
      patch '/api/v1/auth/me',
            params:  { user: { full_name: 'New Name', phone: '+380992222222' } },
            headers: auth_headers(user)

      expect(response).to have_http_status(:ok)
      expect(user.reload).to have_attributes(full_name: 'New Name', phone: '+380992222222')
    end

    it 'does not update protected fields' do
      original_email = user.email

      patch '/api/v1/auth/me',
            params:  {
              user: {
                email:    'changed@example.test',
                password: 'NewPassword1!',
                plan:     'pro'
              }
            },
            headers: auth_headers(user)

      expect(response).to have_http_status(:ok)
      expect(user.reload).to have_attributes(email: original_email, plan: 'free')
    end

    it 'returns 422 for invalid profile data' do
      patch '/api/v1/auth/me',
            params:  { user: { full_name: '', phone: 'bad' } },
            headers: auth_headers(user)

      expect(response).to have_http_status(:unprocessable_content)
    end
  end
end
