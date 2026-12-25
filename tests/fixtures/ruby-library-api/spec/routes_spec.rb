RSpec.describe "Library API" do
  let(:clock) { { today: Date.new(2026, 3, 2) } }
  let(:app) { Library.app(config: test_config, today: -> { clock[:today] }) }

  def add_member(name = "Ada Lovelace", email = "ada@example.com")
    call(:post, "/members", "name" => name, "email" => email)
    json_body
  end

  def add_item(title = "Dune", kind = "book")
    call(:post, "/items", "title" => title, "author" => "Frank Herbert", "kind" => kind)
    json_body
  end

  it "answers the health check without a key" do
    get "/health"
    expect(last_response.status).to eq(200)
    expect(json_body).to eq("status" => "ok")
  end

  it "refuses requests without the API key" do
    get "/items"
    expect(last_response.status).to eq(401)
    expect(json_body).to eq("error" => "missing or invalid API key")
  end

  it "creates and shows a member" do
    call(:post, "/members", "name" => " Ada Lovelace ", "email" => "Ada@Example.com")
    expect(last_response.status).to eq(201)
    expect(last_response.headers["Location"]).to eq("/members/1")
    expect(call(:get, "/members/1").status).to eq(200)
    expect(json_body).to eq("id" => 1, "name" => "Ada Lovelace", "email" => "ada@example.com", "phone" => nil,
                            "role" => "member", "balance_cents" => 0)
  end

  it "reports every invalid member field" do
    call(:post, "/members", "name" => "", "email" => "ada")
    expect(last_response.status).to eq(400)
    expect(json_body["details"].keys).to contain_exactly("name", "email")
  end

  it "creates an item" do
    item = add_item
    expect(item).to include("id" => 1, "title" => "Dune", "kind" => "book", "isbn" => nil)
    call(:post, "/items", "title" => "Dune", "author" => "Frank Herbert", "kind" => "vinyl")
    expect(last_response.status).to eq(400)
  end

  it "lends an item for the configured number of days" do
    member = add_member
    item = add_item
    call(:post, "/loans", "member_id" => member["id"], "item_id" => item["id"])
    expect(last_response.status).to eq(201)
    expect(json_body).to include("title" => "Dune", "borrowed_on" => "2026-03-02", "due_on" => "2026-03-16",
                                 "returned_on" => nil, "days_late" => 0)
  end

  it "refuses an item that is already on loan" do
    item = add_item
    call(:post, "/loans", "member_id" => add_member["id"], "item_id" => item["id"])
    call(:post, "/loans", "member_id" => add_member("Grace", "grace@example.com")["id"], "item_id" => item["id"])
    expect(last_response.status).to eq(409)
    expect(json_body).to eq("error" => "item is already on loan")
  end

  it "refuses a loan over the member's limit" do
    member = add_member
    3.times { |i| call(:post, "/loans", "member_id" => member["id"], "item_id" => add_item("Book #{i}")["id"]) }
    expect(last_response.status).to eq(409)
    expect(call(:get, "/members/#{member['id']}/loans").status).to eq(200)
    expect(json_body.size).to eq(2)
  end

  it "takes an item back on time without a fine" do
    member = add_member
    call(:post, "/loans", "member_id" => member["id"], "item_id" => add_item["id"])
    clock[:today] = Date.new(2026, 3, 16)
    call(:post, "/loans/1/return")
    expect(last_response.status).to eq(200)
    expect(json_body).to include("returned_on" => "2026-03-16", "days_late" => 0, "fine_cents" => 0)
    expect(call(:post, "/loans/1/return").status).to eq(409)
  end

  it "lists overdue loans with the configured columns" do
    call(:post, "/loans", "member_id" => add_member["id"], "item_id" => add_item["id"])
    clock[:today] = Date.new(2026, 3, 20)
    call(:get, "/reports/overdue")
    expect(last_response.status).to eq(200)
    expect(json_body).to eq(
      "as_of" => "2026-03-20",
      "columns" => %w[title member_name member_email due_on days_late],
      "rows" => [["Dune", "Ada Lovelace", "ada@example.com", "2026-03-16", 4]]
    )
  end

  it "answers 404 for unknown records" do
    expect(call(:get, "/members/9").status).to eq(404)
    expect(call(:get, "/loans/9").status).to eq(404)
    expect(call(:post, "/loans/9/return").status).to eq(404)
    expect(json_body).to eq("error" => "loan not found")
  end
end
