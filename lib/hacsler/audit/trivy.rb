# frozen_string_literal: true

module Hacsler
  module Audit
    # CVEs in Docker images (HIGH and CRITICAL only).
    class Trivy < Tool
      BINARY = 'trivy'
      HINT = 'see trivy.dev (apt repository)'

      private

      def arguments(image)
        ['image', '--quiet', '--scanners', 'vuln', '--severity', 'HIGH,CRITICAL', '--format', 'json', image]
      end

      def count(json)
        vulns = Array(json['Results']).flat_map { |result| Array(result['Vulnerabilities']) }
        tally(vulns.map { |vuln| vuln['Severity'] })
      end
    end
  end
end
