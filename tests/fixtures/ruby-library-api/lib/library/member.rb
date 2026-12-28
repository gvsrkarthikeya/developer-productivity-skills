module Library
  class Member
    ROLES = %w[member staff].freeze
    STAFF_LOAN_LIMIT = 20
    EMAIL = /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/

    attr_reader :id
    attr_accessor :name, :email, :phone, :role, :balance_cents

    def self.valid_email?(value)
      value.is_a?(String) && EMAIL.match?(value)
    end

    def initialize(id:, name:, email:, phone: nil, role: "member", balance_cents: 0)
      @id = id
      @name = name
      @email = email
      @phone = phone
      @role = role
      @balance_cents = balance_cents
    end

    def loan_limit(default)
      role == "staff" ? STAFF_LOAN_LIMIT : default
    end

    def to_h
      { id:, name:, email:, phone:, role:, balance_cents: }
    end
  end
end
