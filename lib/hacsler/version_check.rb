# frozen_string_literal: true

module Hacsler
  module VersionCheck
    SEMVER = /\Av?(\d+(?:\.\d+)*)/

    module_function

    # :missing, :current, :outdated, :ahead or :changed (tags not comparable as versions)
    def status(installed, latest)
      return :missing if installed.nil?
      return :current if installed == latest

      a = parse(installed)
      b = parse(latest)
      return :changed unless a && b

      a < b ? :outdated : :ahead
    end

    def parse(tag)
      match = SEMVER.match(tag.to_s)
      Gem::Version.new(match[1]) if match
    end
  end
end
