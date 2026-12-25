module Library
  # ISBN-10 and ISBN-13 numbers. Items store the 13-digit form.
  module Isbn
    module_function

    # Returns the 13 digits of a valid ISBN-10 or ISBN-13, or nil.
    def normalize(text)
      return nil unless text.is_a?(String)

      digits = text.delete(" -").upcase
      case digits
      when /\A\d{9}[\dX]\z/ then valid10?(digits) ? to13(digits) : nil
      when /\A97[89]\d{10}\z/ then valid13?(digits) ? digits : nil
      end
    end

    def valid10?(digits)
      sum = digits.chars.each_with_index.sum { |c, i| (c == "X" ? 10 : c.to_i) * (10 - i) }
      (sum % 11).zero?
    end

    def valid13?(digits)
      (weighted13(digits) % 10).zero?
    end

    def to13(isbn10)
      core = "978#{isbn10[0, 9]}"
      core + ((10 - (weighted13(core) % 10)) % 10).to_s
    end

    def weighted13(digits)
      digits.chars.each_with_index.sum { |c, i| c.to_i * (i.even? ? 1 : 3) }
    end
  end
end
