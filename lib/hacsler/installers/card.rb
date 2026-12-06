# frozen_string_literal: true

require 'fileutils'

module Hacsler
  module Installers
    # A .js card in www/community: from release assets or from the sources.
    class Card < Base
      def path(package) = target('www', 'community', package.name)

      def install(package, release)
        FileUtils.mkdir_p(File.dirname(path(package)))
        File.binwrite(path(package), fetch(release, package.name))
      end

      private

      def fetch(release, filename)
        url = release.asset_url(filename)
        url ? github.download(url) : tarball(release).find_file(filename)
      end
    end
  end
end
