module Library
  # Open loans past their due date, with the columns listed in config/report.yml.
  class OverdueReport
    DEFAULT_PATH = File.expand_path("../../config/report.yml", __dir__)

    attr_reader :columns

    def self.load(path = DEFAULT_PATH)
      new(YAML.safe_load_file(path).fetch("overdue").fetch("columns"))
    end

    def initialize(columns)
      @columns = columns.map(&:to_s)
    end

    def build(summaries, as_of:)
      late = summaries.select { |summary| summary.due_on < as_of }.sort_by(&:due_on)
      rows = late.map { |summary| columns.map { |name| cell(summary.send(:"#{name}")) } }
      { as_of: as_of.iso8601, columns:, rows: }
    end

    private

    def cell(value)
      value.respond_to?(:iso8601) ? value.iso8601 : value
    end
  end
end
