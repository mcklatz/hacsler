# frozen_string_literal: true

module Hacsler
  module Audit
    Finding = Data.define(:tool, :subject, :rule, :severity, :location) do
      def row = [tool, subject, rule, severity, location]
    end
  end
end
