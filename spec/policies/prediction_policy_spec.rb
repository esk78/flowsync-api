# frozen_string_literal: true

require 'rails_helper'

RSpec.describe PredictionPolicy do
  let(:user) { create(:user, :starter) }
  let(:prediction) { create(:prediction, user:) }
  let(:other_prediction) { create(:prediction) }

  it 'allows owners to show predictions and generate new ones' do
    policy = described_class.new(user, prediction)

    expect(policy).to be_show
    expect(policy).to be_latest
    expect(policy).to be_generate
  end

  it 'denies predictions owned by other users' do
    expect(described_class.new(user, other_prediction)).not_to be_show
  end

  it 'scopes records to the current user' do
    prediction
    other_prediction

    expect(described_class::Scope.new(user, Prediction).resolve).to contain_exactly(prediction)
  end
end
