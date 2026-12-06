# frozen_string_literal: true

require_relative 'test_helper'

class OutdatedTest < Minitest::Test
  def test_reports_missing_current_and_outdated
    Dir.mktmpdir do |dir|
      lock = Hacsler::Lockfile.new(dir)
      lock.record(Fixtures::PACKAGES[0], 'v1.0.0')
      lock.record(Fixtures::PACKAGES[1], 'v1.0.0')
      lock.save
      ui = FakeUi.new

      code = outdated(dir, ui, FakeGithub.new(tags: { 'a/card' => 'v2.0.0' }))

      assert_equal 1, code
      assert_equal ['up to date', 'update available', 'not installed'], ui.last_rows.map(&:last)
    end
  end

  private

  def outdated(dir, ui, github)
    Hacsler::Commands::Outdated.new(config_dir: dir, packages: Fixtures::PACKAGES, github: github, ui: ui).call
  end
end
