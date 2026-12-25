module Library
  # In-memory records for members, items and loans.
  class Store
    def initialize
      @members = {}
      @items = {}
      @loans = {}
      @last_id = Hash.new(0)
    end

    def add_member(**attrs) = save(@members, Member.new(id: next_id(:member), **attrs))
    def member(id) = @members[id]
    def members = @members.values

    def add_item(**attrs) = save(@items, Item.new(id: next_id(:item), **attrs))
    def item(id) = @items[id]
    def items = @items.values

    def add_loan(**attrs) = save(@loans, Loan.new(id: next_id(:loan), **attrs))
    def loan(id) = @loans[id]
    def loans = @loans.values

    def open_loans_for_member(member_id)
      loans.select { |loan| loan.member_id == member_id && loan.open? }
    end

    def open_loan_for_item(item_id)
      loans.find { |loan| loan.item_id == item_id && loan.open? }
    end

    private

    def next_id(kind) = @last_id[kind] += 1

    def save(table, record)
      table[record.id] = record
    end
  end
end
