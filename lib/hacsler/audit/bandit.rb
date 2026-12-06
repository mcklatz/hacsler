# frozen_string_literal: true

module Hacsler
  module Audit
    # Static analysis of the integrations' Python code.
    class Bandit < Tool
      BINARY = 'bandit'
      HINT = 'pipx install bandit'

      private

      def arguments(target) = ['-r', target, '-f', 'json', '-q']
      def count(json) = tally(json.fetch('results', []).map { |issue| issue['issue_severity'] })
    end
  end
end
