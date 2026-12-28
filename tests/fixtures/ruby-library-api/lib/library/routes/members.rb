module Library
  module Routes
    module Members
      def self.registered(app)
        app.post "/members" do
          data = body_json
          errors = {}
          name = data["name"]
          errors["name"] = "must be 1 to 100 characters" unless name.is_a?(String) && name.strip.length.between?(1, 100)
          errors["email"] = "must be an email address" unless Member.valid_email?(data["email"])
          phone = data["phone"]
          errors["phone"] = "must be a string" unless phone.nil? || phone.is_a?(String)
          halt json(400, error: "invalid member", details: errors) unless errors.empty?

          member = store.add_member(name: name.strip, email: data["email"].downcase, phone:)
          headers "Location" => "/members/#{member.id}"
          json(201, member.to_h)
        end

        app.get "/members/:id" do
          member = store.member(params[:id].to_i) or halt json(404, error: "member not found")
          json(200, member.to_h)
        end

        app.get "/members/:id/loans" do
          member = store.member(params[:id].to_i) or halt json(404, error: "member not found")
          json(200, store.open_loans_for_member(member.id).map { |loan| summary(loan).to_h })
        end
      end
    end
  end
end
