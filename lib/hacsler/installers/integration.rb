# frozen_string_literal: true

module Hacsler
  module Installers
    class Integration < Base
      def path(package) = target('custom_components', package.name)

      def install(package, release)
        tarball(release).extract_dir("custom_components/#{package.name}", path(package))
      end
    end
  end
end
