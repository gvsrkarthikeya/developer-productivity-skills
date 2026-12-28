module Library
  Item = Struct.new(:id, :title, :author, :kind, :isbn, keyword_init: true)

  class Item
    KINDS = %i[book dvd magazine].freeze

    def self.kind_from(value)
      KINDS.find { |kind| kind.to_s == value }
    end

    def to_h
      { id:, title:, author:, kind: kind.to_s, isbn: }
    end
  end
end
