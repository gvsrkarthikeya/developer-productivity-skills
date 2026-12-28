require "date"
require "json"
require "yaml"
require "sinatra/base"

require_relative "library/config"
require_relative "library/member"
require_relative "library/item"
require_relative "library/loan"
require_relative "library/isbn"
require_relative "library/store"
require_relative "library/fines"
require_relative "library/loan_summary"
require_relative "library/lending"
require_relative "library/overdue_report"
require_relative "library/routes/members"
require_relative "library/routes/items"
require_relative "library/routes/loans"
require_relative "library/routes/reports"
require_relative "library/app"

module Library
  # Builds a Rack app for one library. `today` is called once per request.
  def self.app(config:, store: Store.new, today: -> { Date.today }, report: OverdueReport.load)
    clock = today
    Class.new(App) do
      set :config, config
      set :store, store
      set :today, proc { clock.call }
      set :fines, FineCalculator.new(rates: config.fine_rates, cap_cents: config.fine_cap_cents)
      set :report, report
    end
  end
end
