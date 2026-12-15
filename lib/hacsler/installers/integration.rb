# frozen_string_literal: true

require 'json'

module Hacsler
  module Installers
    # custom_components/<domain> from the release tarball.
    class Integration < Base
      # Placeholder that release workflows replace at build time (Spook, SmartIR, ...).
      # Home Assistant blocks or warns about such versions, so the release tag is written instead.
      PLACEHOLDER_VERSIONS = [nil, '', '0.0.0'].freeze

      def path(package) = target('custom_components', package.name)

      def install(package, release)
        tarball(release).extract_dir("custom_components/#{package.name}", path(package))
        stamp_version(File.join(path(package), 'manifest.json'), release.tag)
      end

      private

      def stamp_version(manifest_path, tag)
        version = tag.to_s.delete_prefix('v')
        return unless File.exist?(manifest_path) && Gem::Version.correct?(version)

        manifest = JSON.parse(File.read(manifest_path))
        return unless PLACEHOLDER_VERSIONS.include?(manifest['version'])

        File.write(manifest_path, "#{JSON.pretty_generate(manifest.merge('version' => version))}\n")
      end
    end
  end
end
