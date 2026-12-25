module Library
  Loan = Struct.new(:id, :item_id, :member_id, :borrowed_on, :due_on, :returned_on, :fine_cents,
                    keyword_init: true) do
    def open?
      returned_on.nil?
    end
  end
end
