# frozen_string_literal: true

require_relative 'test_helper'

class InstallTest < Minitest::Test
  def setup
    @dir = Dir.mktmpdir
    @ui = FakeUi.new
  end

  def teardown = FileUtils.rm_rf(@dir)

  def test_installs_all_packages
    assert_equal 0, run_install(FakeGithub.new)
    assert_equal %w[custom_components/foo/manifest.json themes/themes/dark.yaml www/community/card.js],
                 Dir.glob('**/*.*', base: @dir).sort
  end

  def test_second_run_skips_up_to_date
    run_install(FakeGithub.new)
    github = FakeGithub.new
    run_install(github)

    assert_equal 0, github.downloads
  end

  def test_new_tag_triggers_update
    run_install(FakeGithub.new)
    github = FakeGithub.new(tags: { 'a/foo' => 'v1.1.0' })
    run_install(github)

    assert_equal [%w[foo installed], ['card.js', 'up to date'], ['themes', 'up to date']], statuses
  end

  def test_force_reinstalls
    run_install(FakeGithub.new)
    github = FakeGithub.new
    run_install(github, force: true)

    assert_equal 3, github.downloads
  end

  def test_failure_is_reported_and_others_continue
    assert_equal 1, run_install(FakeGithub.new(broken: ['a/card']))
    assert_equal %w[installed error installed], statuses.map(&:last)
  end

  def test_long_error_is_cut_to_one_short_line
    github = FakeGithub.new(broken: ['a/card'])
    def github.latest_release(repo)
      raise Hacsler::Error, "#{'x' * 300}\nsecond line" if repo == 'a/card'

      super
    end
    run_install(github)

    note = @ui.last_rows[1].last

    assert_equal 100, note.length
    refute_includes note, "\n"
  end

  private

  def run_install(github, force: false)
    Hacsler::Commands::Install.new(config_dir: @dir, packages: Fixtures::PACKAGES, github: github,
                                   ui: @ui, force: force).call
  end

  def statuses = @ui.last_rows.map { |row| [row[0], row[2]] }
end
