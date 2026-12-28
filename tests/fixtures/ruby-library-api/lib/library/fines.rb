module Library
  # Fines for items returned after their due date. Rates are per item kind.
  class FineCalculator
    def initialize(rates:, cap_cents:)
      @rates = rates
      @cap_cents = cap_cents
    end

    def fine_cents(kind, days_late)
      return 0 unless days_late.positive?

      [@rates.fetch(kind, 0) * days_late, @cap_cents].min
    end
  end
end
