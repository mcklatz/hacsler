# frozen_string_literal: true

require 'tempfile'

module Hacsler
  module Commands
    class Audit
      LABELS = { ok: 'clean', issues: 'issues found', absent: 'tool missing', error: 'error' }.freeze
      TOOLS = %w[bandit pip-audit trivy].freeze
      DETAILS_HEADER = %w[Check Integration Rule Severity Location].freeze

      # `only`/`skip` are lists of tool names from TOOLS; giving both is an error.
      def initialize(sources:, ui:, tools: {}, only: [], skip: [], details: false)
        @sources = sources
        @ui = ui
        @bandit = tools.fetch(:bandit) { Hacsler::Audit::Bandit.new }
        @pip_audit = tools.fetch(:pip_audit) { Hacsler::Audit::PipAudit.new }
        @trivy = tools.fetch(:trivy) { Hacsler::Audit::Trivy.new }
        @selected = select_tools(only, skip)
        @details = details
      end

      def call
        results = scan
        @ui.table(%w[Check Target Result Details], results.map { |result| row(result) })
        report_details(results) if @details
        results.any? { |result| result.status == :issues } ? 1 : 0
      end

      private

      def select_tools(only, skip)
        raise Error, 'Use either --only or --skip, not both' if only.any? && skip.any?

        unknown = (only + skip) - TOOLS
        raise Error, "Unknown tool: #{unknown.join(', ')} (known: #{TOOLS.join(', ')})" if unknown.any?

        only.any? ? only : TOOLS - skip
      end

      def scan
        results = []
        @ui.spinner('Starting') do |step|
          @step = step
          results = code_checks + image_checks
        end
        results
      end

      def run_tool(tool, label)
        return [] unless @selected.include?(tool.name)

        @step.call("#{tool.name}: #{label}")
        [yield]
      end

      def code_checks
        dir = @sources.components_dir
        return [] unless Dir.exist?(dir)

        run_tool(@bandit, 'custom_components') { @bandit.call(dir).with(target: 'custom_components') } +
          run_tool(@pip_audit, 'integration requirements') { dependency_check }
      end

      def dependency_check
        requirements = @sources.requirements
        label = "integration requirements (#{requirements.size})"
        return Hacsler::Audit::Result.from_counts(@pip_audit.name, label, {}) if requirements.empty?

        Tempfile.create(%w[requirements .txt]) do |file|
          file.write(requirements.join("\n"))
          file.flush
          @pip_audit.call(file.path).with(target: label)
        end
      end

      def image_checks
        @sources.images.flat_map { |image| run_tool(@trivy, image) { @trivy.call(image) } }
      end

      def report_details(results)
        rows = results.flat_map(&:findings).map(&:row)
        return @ui.info('No findings.') if rows.empty?

        @ui.table(DETAILS_HEADER, rows)
      end

      def row(result)
        [result.tool, result.target, @ui.badge(result.status, LABELS.fetch(result.status)), result.summary]
      end
    end
  end
end
