ENV["RACK_ENV"] = "test"

require "rack/test"
require_relative "../lib/library"

module LibraryHelpers
  API_KEY = "spec-key-0123456789".freeze

  def test_config
    Library::Config.new(
      "api_key" => API_KEY,
      "loan_days" => 14,
      "max_loans" => 2,
      "fines" => { "per_day_cents" => { "book" => 25, "dvd" => 100 }, "cap_cents" => 500 }
    )
  end

  def call(method, path, body = nil)
    header "X-Api-Key", API_KEY
    send(method, path, body && JSON.generate(body), "CONTENT_TYPE" => "application/json")
    last_response
  end

  def json_body
    JSON.parse(last_response.body)
  end
end

RSpec.configure do |config|
  config.include Rack::Test::Methods
  config.include LibraryHelpers
  config.disable_monkey_patching!
  config.order = :random
end
