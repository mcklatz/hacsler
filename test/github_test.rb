# frozen_string_literal: true

require_relative 'test_helper'

class GithubTest < Minitest::Test
  # Octokit stand-in that is always over the rate limit and counts calls.
  class LimitedOctokit
    attr_reader :calls

    def initialize = @calls = 0

    def latest_release(_repo)
      @calls += 1
      raise Octokit::TooManyRequests
    end
  end

  def test_rate_limit_gives_short_hint_and_stops_calling_the_api
    github = Hacsler::Github.new
    octokit = LimitedOctokit.new
    github.instance_variable_set(:@octokit, octokit)

    2.times do
      error = assert_raises(Hacsler::Error) { github.latest_release('a/b') }
      assert_includes error.message, 'GITHUB_TOKEN'
    end
    assert_equal 1, octokit.calls
  end
end
