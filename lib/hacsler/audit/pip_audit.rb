# frozen_string_literal: true

module Hacsler
  module Audit
    # Known vulnerabilities in Python requirements (from the integrations' manifest.json).
    class PipAudit < Tool
      BINARY = 'pip-audit'
      HINT = 'pipx install pip-audit'
      BUCKET = 'vulns'

      private

      def arguments(target) = ['-r', target, '--no-deps', '--disable-pip', '-f', 'json', '--progress-spinner', 'off']

      def findings(json, _target)
        json.fetch('dependencies', []).flat_map do |dep|
          dep.fetch('vulns', []).map { |vuln| finding("#{dep['name']}==#{dep['version']}", vuln['id'], 'n/a') }
        end
      end

      def bucket(_finding) = BUCKET
    end
  end
end
