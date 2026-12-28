module Library
  module Routes
    module Items
      def self.registered(app)
        app.get "/items" do
          json(200, store.items.map(&:to_h))
        end

        app.post "/items" do
          data = body_json
          errors = {}
          %w[title author].each do |field|
            value = data[field]
            errors[field] = "must be 1 to 200 characters" unless value.is_a?(String) && value.strip.length.between?(1, 200)
          end
          kind = Item.kind_from(data["kind"])
          errors["kind"] = "must be one of #{Item::KINDS.join(', ')}" unless kind
          isbn = nil
          unless data["isbn"].nil?
            isbn = Isbn.normalize(data["isbn"])
            errors["isbn"] = "must be a valid ISBN-10 or ISBN-13" unless isbn
          end
          halt json(400, error: "invalid item", details: errors) unless errors.empty?

          item = store.add_item(title: data["title"].strip, author: data["author"].strip, kind:, isbn:)
          headers "Location" => "/items/#{item.id}"
          json(201, item.to_h)
        end

        app.get "/items/:id" do
          item = store.item(params[:id].to_i) or halt json(404, error: "item not found")
          json(200, item.to_h)
        end
      end
    end
  end
end
