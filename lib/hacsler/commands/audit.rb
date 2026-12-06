# frozen_string_literal: true

require 'tempfile'

module Hacsler
  module Commands
    class Audit
      LABELS = { ok: 'clean', issues: 'issues found', absent: 'tool missing', error: 'error' }.freeze

      def initialize(sources:, ui:, tools: {})
        @sources = sources
        @ui = ui
        @bandit = tools.fetch(:bandit) { Hacsler::Audit::Bandit.new }
        @pip_audit = tools.fetch(:pip_audit) { Hacsler::Audit::PipAudit.new }
        @trivy = tools.fetch(:trivy) { Hacsler::Audit::Trivy.new }
      end

      def call
        results = []
        @ui.spinner('Scanning integrations and images') { results = code_checks + image_checks }
        @ui.table(%w[Check Target Result Details], results.map { |result| row(result) })
        results.any? { |result| result.status == :issues } ? 1 : 0
      end

      private

      def code_checks
        dir = @sources.components_dir
        return [] unless Dir.exist?(dir)

        [@bandit.call(dir).with(target: 'custom_components'), dependency_check]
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

      def image_checks = @sources.images.map { |image| @trivy.call(image) }

      def row(result)
        [result.tool, result.target, @ui.badge(result.status, LABELS.fetch(result.status)), result.summary]
      end
    end
  end
end
