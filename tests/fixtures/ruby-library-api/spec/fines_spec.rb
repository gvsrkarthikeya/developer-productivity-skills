RSpec.describe Library::FineCalculator do
  subject(:fines) { described_class.new(rates: { book: 25, dvd: 100 }, cap_cents: 500) }

  it "charges nothing for an item returned on time" do
    expect(fines.fine_cents(:book, 0)).to eq(0)
  end

  it "charges the daily rate of the item's kind" do
    expect(fines.fine_cents(:book, 3)).to eq(75)
    expect(fines.fine_cents(:dvd, 2)).to eq(200)
  end

  it "stops at the cap" do
    expect(fines.fine_cents(:dvd, 30)).to eq(500)
  end

  it "charges nothing for a kind without a rate" do
    expect(fines.fine_cents(:magazine, 10)).to eq(0)
  end
end
