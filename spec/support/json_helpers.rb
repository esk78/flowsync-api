# frozen_string_literal: true

module JsonHelpers
  def json_body
    JSON.parse(response.body, symbolize_names: true)
  end

  def json_data
    json_body[:data]
  end

  def json_errors
    json_body[:errors]
  end

  def json_meta
    json_body[:meta]
  end
end
