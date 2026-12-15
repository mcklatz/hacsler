# frozen_string_literal: true

require 'faraday'
require 'faraday/follow_redirects'
require 'faraday/retry'
require 'octokit'

module Hacsler
  # GitHub access: release metadata via Octokit, file downloads via Faraday.
  # GITHUB_TOKEN in the environment raises the API limit from 60 to 5000 requests per hour.
  class Github

    RATE_LIMIT = 'GitHub API rate limit (60 requests/hour without a token): set GITHUB_TOKEN, see README'

    def initialize(token: ENV.fetch('GITHUB_TOKEN', nil))
      @octokit = Octokit::Client.new(access_token: token)
      @http = Faraday.new do |conn|
        conn.request :retry
        conn.response :follow_redirects
        conn.response :raise_error
      end
    end

    # Latest release; falls back to the default branch tarball when there are no releases.
    # Once the rate limit is hit, the remaining packages fail at once instead of making more requests.
    def latest_release(repo)
      raise Error, RATE_LIMIT if @rate_limited

      Release.from_octokit(@octokit.latest_release(repo))
    rescue Octokit::NotFound
      Release.new(tag: 'HEAD', assets: {}, tarball_url: @octokit.archive_link(repo, format: 'tarball'))
    rescue Octokit::TooManyRequests
      @rate_limited = true
      raise Error, RATE_LIMIT
    end

    def download(url)
      @http.get(url).body
    end
  end
end
