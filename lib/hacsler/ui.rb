# frozen_string_literal: true

require 'pastel'
require 'tty-progressbar'
require 'tty-screen'
require 'tty-spinner'
require 'tty-table'

module Hacsler
  class Ui
    STATUS_STYLES = {
      installed: %i[green], skipped: %i[dim], failed: %i[red bold],
      current: %i[green], outdated: %i[yellow bold], missing: %i[cyan], ahead: %i[magenta], changed: %i[yellow],
      ok: %i[green], issues: %i[red bold], absent: %i[dim], error: %i[red]
    }.freeze
    BAR_FORMAT = '[:bar] :current/:total :percent  :package'

    def initialize(output: $stdout)
      @output = output
      @pastel = Pastel.new(enabled: output.tty?)
    end

    def title(text) = @output.puts(@pastel.bold.cyan("▸ #{text}"))
    def success(text) = @output.puts(@pastel.green("✔ #{text}"))
    def failure(text) = @output.puts(@pastel.red("✖ #{text}"))
    def info(text) = @output.puts(@pastel.dim(text))

    def badge(status, text = status.to_s)
      @pastel.decorate(text, *STATUS_STYLES.fetch(status, []))
    end

    def progress(total)
      TTY::ProgressBar.new(BAR_FORMAT, total: total, width: 30, complete: '█', incomplete: '░', output: @output)
    end

    # Yields a callable: `step.call('text')` changes the label while the spinner runs.
    def spinner(text)
      spinner = TTY::Spinner.new('[:spinner] :title', format: :dots, output: @output)
      spinner.update(title: text)
      spinner.auto_spin
      yield ->(label) { spinner.update(title: label) }
    ensure
      spinner&.success(@pastel.green('done'))
    end

    def table(header, rows)
      table = TTY::Table.new(header: header, rows: rows)
      width = TTY::Screen.width
      # Narrow terminal: shrink and wrap columns instead of switching to the vertical layout.
      resize = table.width + (header.size * 3) > width
      @output.puts table.render(:unicode, padding: [0, 1], resize: resize, multiline: true, width: width)
    end
  end
end
