# frozen_string_literal: true

require_relative 'test_helper'

class AuditTest < Minitest::Test
  CommandResult = Struct.new(:out, :err)

  # Fakes running tools: name => JSON output.
  class FakeCommand
    def initialize(outputs) = @outputs = outputs
    def run!(name, *) = CommandResult.new(@outputs.fetch(name), '')
  end

  # Fakes looking tools up in PATH.
  class FakeWhich
    def initialize(present) = @present = present
    def exist?(name) = @present.include?(name)
  end

  BANDIT_ISSUES = [
    { issue_severity: 'HIGH', test_id: 'B602', test_name: 'subprocess_popen_with_shell_equals_true',
      filename: 'dir/custom_components/foo/api.py', line_number: 12 },
    { issue_severity: 'LOW', test_id: 'B101', test_name: 'assert_used',
      filename: 'elsewhere/x.py', line_number: 3 }
  ].freeze
  TRIVY_VULN = { VulnerabilityID: 'CVE-1', Severity: 'CRITICAL', PkgName: 'openssl', InstalledVersion: '3.0' }.freeze

  OUTPUTS = {
    'bandit' => { results: BANDIT_ISSUES },
    'pip-audit' => { dependencies: [{ name: 'requests', version: '2.0.0', vulns: [{ id: 'X' }] }] },
    'trivy' => { Results: [{ Vulnerabilities: [TRIVY_VULN] }, { Vulnerabilities: nil }] }
  }.transform_values(&:to_json)

  def test_parses_tool_outputs
    assert_equal({ 'high' => 1, 'low' => 1 }, tool(Hacsler::Audit::Bandit).call('dir').counts)
    assert_equal({ 'vulns' => 1 }, tool(Hacsler::Audit::PipAudit).call('req.txt').counts)
    assert_equal({ 'critical' => 1 }, tool(Hacsler::Audit::Trivy).call('img').counts)
  end

  def test_bandit_findings_carry_integration_rule_and_location
    rows = tool(Hacsler::Audit::Bandit).call('dir').findings.map(&:row)

    assert_equal ['bandit', 'foo', 'B602 subprocess_popen_with_shell_equals_true', 'high',
                  'dir/custom_components/foo/api.py:12'], rows.first
    assert_equal '-', rows.last[1]
  end

  def test_pip_audit_and_trivy_findings
    assert_equal [['pip-audit', 'requests==2.0.0', 'X', 'n/a', nil]],
                 tool(Hacsler::Audit::PipAudit).call('req.txt').findings.map(&:row)
    assert_equal [['trivy', 'img', 'CVE-1', 'critical', 'openssl 3.0']],
                 tool(Hacsler::Audit::Trivy).call('img').findings.map(&:row)
  end

  def test_missing_tool_is_reported_not_raised
    result = tool(Hacsler::Audit::Trivy, present: []).call('img')

    assert_equal :absent, result.status
  end

  def test_sources_collect_pinned_requirements_and_images
    Dir.mktmpdir do |dir|
      sources = build_sources(dir)

      assert_equal ['requests==2.0.0'], sources.requirements
      assert_equal %w[eclipse-mosquitto:2 homeassistant/home-assistant:stable], sources.images.sort
    end
  end

  def test_command_returns_one_when_issues_found
    Dir.mktmpdir do |dir|
      assert_equal 1, command(dir, ui: FakeUi.new).call
    end
  end

  def test_spinner_reports_each_step
    Dir.mktmpdir do |dir|
      ui = FakeUi.new
      command(dir, ui: ui).call

      assert_equal ['bandit: custom_components', 'pip-audit: integration requirements',
                    'trivy: eclipse-mosquitto:2', 'trivy: homeassistant/home-assistant:stable'],
                   ui.steps.drop(1).first(2) + ui.steps.drop(3).sort
    end
  end

  def test_skip_leaves_tool_out
    Dir.mktmpdir do |dir|
      ui = FakeUi.new
      command(dir, ui: ui, skip: ['trivy']).call

      assert_equal %w[bandit pip-audit], ui.last_rows.map(&:first)
    end
  end

  def test_only_runs_selected_tool
    Dir.mktmpdir do |dir|
      ui = FakeUi.new
      command(dir, ui: ui, only: ['bandit']).call

      assert_equal ['bandit'], ui.last_rows.map(&:first)
    end
  end

  def test_only_and_skip_together_are_rejected
    Dir.mktmpdir do |dir|
      assert_raises(Hacsler::Error) { command(dir, ui: FakeUi.new, only: ['bandit'], skip: ['trivy']) }
    end
  end

  def test_unknown_tool_is_rejected
    Dir.mktmpdir do |dir|
      error = assert_raises(Hacsler::Error) { command(dir, ui: FakeUi.new, skip: ['nope']) }

      assert_match(/Unknown tool: nope/, error.message)
    end
  end

  def test_details_table_lists_findings
    Dir.mktmpdir do |dir|
      ui = FakeUi.new
      command(dir, ui: ui, details: true).call

      assert_equal Hacsler::Commands::Audit::DETAILS_HEADER, ui.tables.last.first
      assert_equal %w[bandit bandit pip-audit trivy trivy], ui.last_rows.map(&:first).sort
    end
  end

  def test_no_details_table_by_default
    Dir.mktmpdir do |dir|
      ui = FakeUi.new
      command(dir, ui: ui).call

      assert_equal 1, ui.tables.size
    end
  end

  private

  def command(dir, ui:, **options)
    tools = { bandit: tool(Hacsler::Audit::Bandit), pip_audit: tool(Hacsler::Audit::PipAudit),
              trivy: tool(Hacsler::Audit::Trivy) }
    Hacsler::Commands::Audit.new(sources: build_sources(dir), ui: ui, tools: tools, **options)
  end

  def tool(klass, present: OUTPUTS.keys)
    klass.new(command: FakeCommand.new(OUTPUTS), which: FakeWhich.new(present))
  end

  def build_sources(dir)
    target = File.join(dir, 'custom_components')
    Hacsler::Tarball.new(TarballFactory.sample).extract_dir('custom_components', target)
    compose = File.join(dir, 'docker-compose.yml')
    File.write(compose, { 'services' => { 'ha' => { 'image' => 'homeassistant/home-assistant:stable' },
                                          'mqtt' => { 'image' => 'eclipse-mosquitto:2' } } }.to_yaml)
    Hacsler::Audit::Sources.new(config_dir: dir, compose_file: compose)
  end
end
