# frozen_string_literal: true

module Hacsler
  module Audit
    # Static analysis of the integrations' Python code.
    class Bandit < Tool
      BINARY = 'bandit'
      HINT = 'pipx install bandit'
      INTEGRATION = %r{custom_components/([^/]+)/}

      private

      def arguments(target) = ['-r', target, '-f', 'json', '-q']

      def findings(json, _target)
        json.fetch('results', []).map do |issue|
          finding(integration(issue['filename']),
                  "#{issue['test_id']} #{issue['test_name']}".strip,
                  issue['issue_severity'],
                  "#{issue['filename']}:#{issue['line_number']}")
        end
      end

      def integration(path) = path.to_s[INTEGRATION, 1] || '-'
    end
  end
end
