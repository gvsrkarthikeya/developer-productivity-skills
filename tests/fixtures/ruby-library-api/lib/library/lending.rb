module Library
  # Borrowing and returning items.
  class Lending
    NotFound = Class.new(StandardError)
    Conflict = Class.new(StandardError)

    def initialize(store:, config:, fines:)
      @store = store
      @config = config
      @fines = fines
    end

    def borrow(member_id:, item_id:, today:)
      member = @store.member(member_id) or raise NotFound, "member not found"
      item = @store.item(item_id) or raise NotFound, "item not found"
      raise Conflict, "item is already on loan" if @store.open_loan_for_item(item.id)

      limit = member.loan_limit(@config.max_loans)
      raise Conflict, "member has #{limit} items on loan" if @store.open_loans_for_member(member.id).size >= limit

      @store.add_loan(item_id: item.id, member_id: member.id, borrowed_on: today,
                      due_on: today + @config.loan_days, fine_cents: 0)
    end

    def check_in(loan_id, today:)
      loan = @store.loan(loan_id) or raise NotFound, "loan not found"
      raise Conflict, "loan was already returned" unless loan.open?

      loan.returned_on = today
      summary = LoanSummary.new(loan, item: @store.item(loan.item_id), member: @store.member(loan.member_id), today:)
      loan.fine_cents = @fines.fine_cents(summary.item.kind, summary.days_late)
      summary.member.balance_cents += loan.fine_cents
      loan
    end
  end
end
