# frozen_string_literal: true

module Hacsler
  module Audit
    # Known vulnerabilities in Python requirements (from the integrations' manifest.json).
    class PipAudit < Tool
      BINARY = 'pip-audit'
      HINT = 'pipx install pip-audit'

      private

      def arguments(target) = ['-r', target, '--no-deps', '--disable-pip', '-f', 'json', '--progress-spinner', 'off']

      def count(json)
        vulns = json.fetch('dependencies', []).sum { |dep| dep.fetch('vulns', []).size }
        { 'vulns' => vulns }
      end
    end
  end
end
