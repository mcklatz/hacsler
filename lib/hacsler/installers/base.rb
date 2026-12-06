# frozen_string_literal: true

module Hacsler
  module Installers
    class Base
      def initialize(config_dir:, github:)
        @config_dir = config_dir
        @github = github
      end

      def installed?(package)
        File.exist?(path(package))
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
