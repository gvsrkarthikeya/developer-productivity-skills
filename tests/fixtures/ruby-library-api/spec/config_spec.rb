require "tempfile"

RSpec.describe Library::Config do
  def load(data)
    Tempfile.create(["library", ".json"]) do |file|
      file.write(JSON.generate(data))
      file.flush
      described_class.load(file.path)
    end
  end

  it "reads the settings file" do
    config = load("api_key" => "k" * 16, "loan_days" => 7, "max_loans" => 3)
    expect([config.api_key, config.loan_days, config.max_loans]).to eq(["k" * 16, 7, 3])
  end

  it "uses defaults for missing settings" do
    config = load("api_key" => "k" * 16)
    expect([config.loan_days, config.max_loans, config.fine_cap_cents]).to eq([21, 5, 2000])
  end

  it "refuses a short API key" do
    expect { load("api_key" => "short") }.to raise_error(ArgumentError, /at least 16/)
  end
end
