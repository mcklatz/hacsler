# frozen_string_literal: true

module Hacsler
  module Audit
    Result = Data.define(:tool, :target, :status, :counts, :note) do
      def self.from_counts(tool, target, counts)
        new(tool: tool, target: target, status: counts.values.sum.zero? ? :ok : :issues, counts: counts, note: nil)
      end

      def self.absent(tool, target, hint)
        new(tool: tool, target: target, status: :absent, counts: {}, note: hint)
      end

      def self.error(tool, target, message)
        new(tool: tool, target: target, status: :error, counts: {}, note: message)
      end

      def summary
        return note.to_s if counts.empty?

        counts.map { |level, count| "#{level}: #{count}" }.join(', ')
      end
    end
  end
end
