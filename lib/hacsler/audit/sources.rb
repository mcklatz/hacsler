# frozen_string_literal: true

require 'json'
require 'yaml'

module Hacsler
  module Audit
    class Sources
      def initialize(config_dir:, compose_file:)
        @config_dir = config_dir
        @compose_file = compose_file
      end

      def components_dir = File.join(@config_dir, 'custom_components')

      # Pinned versions only (pkg==1.2.3): pip-audit cannot check others without pip.
      def requirements
        manifests.flat_map { |manifest| JSON.parse(File.read(manifest)).fetch('requirements', []) }
                 .select { |req| req.include?('==') }.uniq.sort
      end

      def images
        return [] unless File.file?(@compose_file.to_s)

        YAML.safe_load_file(@compose_file).fetch('services', {}).values.filter_map { |svc| svc['image'] }.uniq
      end

      private

      def manifests = Dir.glob(File.join(components_dir, '*', 'manifest.json'))
    end
  end
end
