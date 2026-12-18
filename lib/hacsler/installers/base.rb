# frozen_string_literal: true

module Hacsler
  module Installers
    class Base
      def initialize(config_dir:, github:)
        @config_dir = config_dir
        @github = github
      end

      # files: what the lock recorded at install time (only cards record files).
      def installed?(package, _files = nil)
        File.exist?(path(package))
      end

      # Installs; returns the files to record in the lock, or nil. previous: what the lock recorded before.
      def install_with(package, release, _previous = nil)
        install(package, release)
        nil
      end

      private

      attr_reader :github

      def tarball(release)
        Tarball.new(github.download(release.tarball_url))
      end

      def target(*parts)
        File.join(@config_dir, *parts)
      end
    end
  end
end
