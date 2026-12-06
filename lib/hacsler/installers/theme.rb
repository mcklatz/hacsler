# frozen_string_literal: true

module Hacsler
  module Installers
    class Theme < Base
      def path(package) = target('themes', package.name)

      def install(package, release)
        tarball(release).extract_dir('themes', path(package))
      end
    end
  end
end
