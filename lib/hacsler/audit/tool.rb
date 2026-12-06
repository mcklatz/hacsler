# frozen_string_literal: true

require 'json'
require 'tty-command'
require 'tty-which'

module Hacsler
  module Audit
    class Tool
      def initialize(command: TTY::Command.new(printer: :null), which: TTY::Which)
        @command = command
        @which = which
      end

      def name = self.class::BINARY

      def call(target)
        return absent(target) unless @which.exist?(name)

        Result.from_counts(name, target, count(JSON.parse(run(target))))
      rescue StandardError => e
        Result.error(name, target, e.message.lines.first.to_s.strip)
      end

      private

      def absent(target) = Result.absent(name, target, "not installed: #{self.class::HINT}")

      # Many scanners exit with 1 when they find something; that is not a failure.
      def run(target)
        result = @command.run!(name, *arguments(target))
        raise Error, result.err.strip if result.out.strip.empty?

        result.out
      end

      def tally(levels)
        levels.map { |level| level.to_s.downcase }.tally.sort.to_h
      end
    end
  end
end
