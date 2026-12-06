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

      def findings(json, image)
        Array(json['Results']).flat_map do |result|
          Array(result['Vulnerabilities']).map { |vuln| vulnerability(image, vuln) }
        end
      end

      def vulnerability(image, vuln)
        finding(image, vuln['VulnerabilityID'], vuln['Severity'], "#{vuln['PkgName']} #{vuln['InstalledVersion']}".strip)
      end
    end
  end
end
