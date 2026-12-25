module Library
  # A loan with its item and member, as of a given day.
  class LoanSummary
    attr_reader :loan, :item, :member

    def initialize(loan, item:, member:, today:)
      @loan = loan
      @item = item
      @member = member
      @today = today
    end

    def title = item.title
    def member_name = member.name
    def member_email = member.email
    def due_on = loan.due_on

    def days_late
      [((loan.returned_on || @today) - loan.due_on).to_i, 0].max
    end

    def to_h
      {
        id: loan.id,
        item_id: item.id,
        member_id: member.id,
        title:,
        borrowed_on: loan.borrowed_on.iso8601,
        due_on: due_on.iso8601,
        returned_on: loan.returned_on&.iso8601,
        days_late:,
        fine_cents: loan.fine_cents
      }
    end
  end
end
