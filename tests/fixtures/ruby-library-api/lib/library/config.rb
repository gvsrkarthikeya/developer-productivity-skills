module Library
  # Settings read from config/library.json (or the file in LIBRARY_CONFIG).
  class Config
    attr_reader :api_key, :loan_days, :max_loans, :fine_rates, :fine_cap_cents

    def self.load(path)
      new(JSON.parse(File.read(path)))
    end

    def initialize(data)
      @api_key = data.fetch("api_key").to_s
      raise ArgumentError, "api_key must be at least 16 characters" if @api_key.length < 16

      @loan_days = Integer(data.fetch("loan_days", 21))
      @max_loans = Integer(data.fetch("max_loans", 5))
      fines = data.fetch("fines", {})
      @fine_rates = fines.fetch("per_day_cents", {})
      @fine_cap_cents = Integer(fines.fetch("cap_cents", 2000))
    end
  end
end
