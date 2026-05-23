# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Ai::Adapters::OpenaiAdapter do
  it 'sends a chat completions request and returns text' do
    client = build(:ai_client, provider: :openai, api_key: 'sk-openai', model: 'gpt-test')
    stub_url_validation
    stubs = Faraday::Adapter::Test::Stubs.new do |stub|
      stub.post('/v1/chat/completions') do |env|
        expect(env.request_headers['Authorization']).to eq("Bearer #{client.api_key}")
        expect(JSON.parse(env.body)).to include('model' => 'gpt-test')
        [200, { 'content-type' => 'application/json' }, { choices: [{ message: { content: '{"ok":true}' } }] }.to_json]
      end
    end

    adapter = described_class.new(client, connection: Faraday.new { |f| f.request :json; f.response :json; f.adapter :test, stubs })

    expect(adapter.complete('prompt')).to eq('{"ok":true}')
  end

  it 'maps unauthorized responses as non-retryable' do
    client = build(:ai_client, provider: :openai)
    stub_url_validation
    stubs = Faraday::Adapter::Test::Stubs.new do |stub|
      stub.post('/v1/chat/completions') { [401, { 'content-type' => 'application/json' }, { error: 'secret' }.to_json] }
    end

    adapter = described_class.new(client, connection: Faraday.new { |f| f.request :json; f.response :json; f.adapter :test, stubs })

    expect { adapter.complete('prompt') }.to raise_error(Ai::NonRetryableProviderError, 'openai status 401')
  end

  def stub_url_validation
    allow_any_instance_of(Ai::ClientUrlValidator).to receive(:normalize).and_return('https://api.openai.com')
  end
end
