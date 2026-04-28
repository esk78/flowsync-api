# frozen_string_literal: true

module Ai
  class CashFlowPredictorService
    HORIZON_DAYS  = 14   # how many days ahead to predict
    LOOKBACK_DAYS = 90   # historical window for pattern detection

    def initialize(user)
      @user = user
    end

    def call
      prediction = @user.predictions.create!(
        predicted_for: HORIZON_DAYS.days.from_now.to_date,
        status:        :processing
      )

      result = run_prediction

      prediction.update!(
        projected_balance: result[:projected_balance],
        risk_score:        result[:risk_score],
        factors:           result[:factors],
        status:            Prediction.status_from_score(result[:risk_score])
      )

      # Fire an alert if the risk is high enough to notify the user
      AlertJob.perform_later(@user.id, prediction.id) if prediction.high_risk?

      prediction
    rescue => e
      Rails.logger.error "CashFlowPredictorService failed for user #{@user.id}: #{e.message}"
      raise
    end

    private

    def run_prediction
      prompt   = build_prompt
      response = call_ai_api(prompt)
      parse_response(response)
    end

    def build_prompt
      transactions = recent_transactions_summary
      balance      = total_current_balance

      <<~PROMPT
        You are a financial analyst. Analyze the following business cash flow data
        and predict whether a cash flow gap will occur in the next #{HORIZON_DAYS} days.

        Current total balance: #{balance} UAH

        Transaction summary for the last #{LOOKBACK_DAYS} days:
        #{transactions}

        Respond ONLY with a valid JSON object:
        {
          "projected_balance": ,
          "risk_score": ,
          "factors": [
            { "type": "string", "label": "string", "amount": , "expected_on": "YYYY-MM-DD" }
          ]
        }
      PROMPT
    end

    def call_ai_api(prompt)
      client   = Anthropic::Client.new(api_key: ENV.fetch('ANTHROPIC_API_KEY'))
      response = client.messages(
        model:      'claude-sonnet-4-20250514',
        max_tokens: 1024,
        messages:   [{ role: 'user', content: prompt }]
      )
      response.content.first.text
    end

    def parse_response(raw)
      JSON.parse(raw, symbolize_names: true)
    rescue JSON::ParserError => e
      raise "AI returned invalid JSON: #{e.message}"
    end

    def recent_transactions_summary
      @user.transactions
           .confirmed
           .for_period(LOOKBACK_DAYS.days.ago.to_date, Date.current)
           .group(:direction)
           .select('direction, COUNT(*) as count, SUM(amount) as total')
           .map { |r| "#{r.direction}: #{r.count} txns, total #{r.total} UAH" }
           .join("\n")
    end

    def total_current_balance
      @user.accounts.sum(:balance)
    end
  end
end
