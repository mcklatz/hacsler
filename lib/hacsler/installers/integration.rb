# frozen_string_literal: true

require 'json'

module Hacsler
  module Installers
    # custom_components/<domain> from a "<domain>.zip" release asset when there is one (HACS zip_release
    # repositories such as Fluvy keep the built files only there), otherwise from the source tarball.
    class Integration < Base
      # Placeholder that release workflows replace at build time (Spook, SmartIR, ...).
      # Home Assistant blocks or warns about such versions, so the release tag is written instead.
      PLACEHOLDER_VERSIONS = [nil, '', '0.0.0'].freeze

      def path(package) = target('custom_components', package.name)

      def install(package, release)
        zip_url = release.asset_url("#{package.name}.zip")
        if zip_url
          install_zip(package, ZipArchive.new(github.download(zip_url)))
        else
          tarball(release).extract_dir("custom_components/#{package.name}", path(package))
        end
        stamp_version(File.join(path(package), 'manifest.json'), release.tag)
      end

      private

      # The zip may hold custom_components/<domain>/, <domain>/ or the folder's content at its root.
      def install_zip(package, zip)
        roots = ["custom_components/#{package.name}", package.name, '']
        root = roots.find { |dir| zip.include?([dir, 'manifest.json'].reject(&:empty?).join('/')) }
        raise Error, "manifest.json not found in #{package.name}.zip" unless root

        zip.extract_dir(root, path(package))
      end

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
