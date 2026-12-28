module Library
  class App < Sinatra::Base
    set :show_exceptions, false
    set :raise_errors, false

    helpers do
      def json(code, data)
        status code
        content_type :json
        JSON.generate(data)
      end

      def body_json
        request.body.rewind if request.body.respond_to?(:rewind)
        data = JSON.parse(request.body.read)
        halt json(400, error: "body must be a JSON object") unless data.is_a?(Hash)
        data
      rescue JSON::ParserError
        halt json(400, error: "body must be a JSON object")
      end

      def store = settings.store
      def today = @today ||= settings.today

      def lending
        Lending.new(store:, config: settings.config, fines: settings.fines)
      end

      def summary(loan)
        LoanSummary.new(loan, item: store.item(loan.item_id), member: store.member(loan.member_id), today:)
      end
    end

    before do
      next if request.path_info == "/health"

      key = request.env["HTTP_X_API_KEY"].to_s
      halt json(401, error: "missing or invalid API key") unless Rack::Utils.secure_compare(settings.config.api_key, key)
    end

    get "/health" do
      json(200, status: "ok")
    end

    register Routes::Members
    register Routes::Items
    register Routes::Loans
    register Routes::Reports

    error Lending::NotFound do
      json(404, error: env["sinatra.error"].message)
    end

    error Lending::Conflict do
      json(409, error: env["sinatra.error"].message)
    end

    error do
      json(500, error: "internal error")
    end
  end
end
