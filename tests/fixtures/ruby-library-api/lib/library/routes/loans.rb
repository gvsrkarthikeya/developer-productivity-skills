module Library
  module Routes
    module Loans
      def self.registered(app)
        app.post "/loans" do
          data = body_json
          member_id, item_id = data.values_at("member_id", "item_id")
          unless member_id.is_a?(Integer) && item_id.is_a?(Integer)
            halt json(400, error: "member_id and item_id must be integers")
          end

          loan = lending.borrow(member_id:, item_id:, today:)
          headers "Location" => "/loans/#{loan.id}"
          json(201, summary(loan).to_h)
        end

        app.get "/loans/:id" do
          loan = store.loan(params[:id].to_i) or halt json(404, error: "loan not found")
          json(200, summary(loan).to_h)
        end

        app.post "/loans/:id/return" do
          loan = lending.check_in(params[:id].to_i, today:)
          json(200, summary(loan).to_h)
        end
      end
    end
  end
end
