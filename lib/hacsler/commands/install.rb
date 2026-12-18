# frozen_string_literal: true

module Hacsler
  module Commands
    # Installs/updates packages, skipping up-to-date ones unless forced. Returns the exit code.
    class Install
      LABELS = { installed: 'installed', skipped: 'up to date', failed: 'error' }.freeze
      HEADER = ['Package', 'Kind', 'Status', 'Version / error'].freeze
      MAX_MESSAGE = 100

      def initialize(config_dir:, packages:, github:, ui:, force: false)
        @config_dir = config_dir
        @packages = packages
        @github = github
        @ui = ui
        @force = force
        @lock = Lockfile.new(config_dir)
        @results = []
      end

      def call
        @ui.title("Installing #{@packages.size} packages")
        bar = @ui.progress(@packages.size)
        @packages.each { |package| process(package, bar) }
        @lock.save
        report
      end

      private

      def process(package, bar)
        bar.advance(0, package: package.name)
        @results << [package, *install_one(package)]
        bar.advance(1, package: package.name)
      end

      def install_one(package)
        installer = Installers.for(package.kind).new(config_dir: @config_dir, github: @github)
        release = @github.latest_release(package.repo)
        return [:skipped, release.tag] if up_to_date?(installer, package, release)

        files = installer.install_with(package, release, @lock.files(package))
        @lock.record(package, release.tag, files)
        [:installed, release.tag]
      rescue StandardError => e
        [:failed, short_message(e)]
      end

      def up_to_date?(installer, package, release)
        !@force && @lock.version(package) == release.tag && installer.installed?(package, @lock.files(package))
      end

      def report
        @ui.table(HEADER, @results.map { |pkg, status, note| row(pkg, status, note) })
        failed = @results.count { |_, status| status == :failed }
        return finish_ok if failed.zero?

        @ui.failure("Failed: #{failed}")
        1
      end

      def row(package, status, note)
        [package.name, package.kind, @ui.badge(status, LABELS.fetch(status)), note]
      end

      def finish_ok
        @ui.success('Done. Restart HA: docker compose restart homeassistant')
        0
      end

      # One line, so a long API error does not squeeze the table columns.
      def short_message(error)
        line = error.message.lines.first.to_s.strip
        line.length > MAX_MESSAGE ? "#{line[0, MAX_MESSAGE - 1]}…" : line
      end
    end
  end
end
