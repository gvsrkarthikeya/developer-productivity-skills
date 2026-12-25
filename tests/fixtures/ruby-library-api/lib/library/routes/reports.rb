module Library
  module Routes
    module Reports
      def self.registered(app)
        app.get "/reports/overdue" do
          summaries = store.loans.select(&:open?).map { |loan| summary(loan) }
          json(200, settings.report.build(summaries, as_of: today))
        end
      end
    end
  end
end
