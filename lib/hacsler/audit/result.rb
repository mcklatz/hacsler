# frozen_string_literal: true

module Hacsler
  module Audit
    Result = Data.define(:tool, :target, :status, :counts, :note, :findings) do
      def self.from_counts(tool, target, counts, findings = [])
        new(tool: tool, target: target, status: counts.values.sum.zero? ? :ok : :issues, counts: counts, note: nil,
            findings: findings)
      end

      def self.absent(tool, target, hint)
        new(tool: tool, target: target, status: :absent, counts: {}, note: hint, findings: [])
      end

      def self.error(tool, target, message)
        new(tool: tool, target: target, status: :error, counts: {}, note: message, findings: [])
      end

      def summary
        return note.to_s if counts.empty?

        counts.map { |level, count| "#{level}: #{count}" }.join(', ')
      end
    end
  end
end
