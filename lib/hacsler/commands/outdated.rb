# frozen_string_literal: true

module Hacsler
  module Commands
    # Table of installed / latest / status. Exits 1 when something can be updated.
    class Outdated
      LABELS = { current: 'up to date', outdated: 'update available', missing: 'not installed',
                 ahead: 'newer than release', changed: 'different tag', failed: 'error' }.freeze

      def initialize(config_dir:, packages:, github:, ui:)
        @packages = packages
        @github = github
        @ui = ui
        @lock = Lockfile.new(config_dir)
      end

      def call
        rows = nil
        @ui.spinner("Checking #{@packages.size} packages on GitHub") { rows = @packages.map { |pkg| check(pkg) } }
        @ui.table(%w[Package Kind Installed Latest Status], rows.map { |row| render(row) })
        rows.any? { |row| %i[outdated missing].include?(row.last) } ? 1 : 0
      end

      private

      def check(package)
        installed = @lock.version(package)
        latest = @github.latest_release(package.repo).tag
        [package, installed, latest, VersionCheck.status(installed, latest)]
      rescue StandardError
        [package, installed, '?', :failed]
      end

      def render((package, installed, latest, status))
        [package.name, package.kind, installed || '—', latest, @ui.badge(status, LABELS.fetch(status))]
      end
    end
  end
end
