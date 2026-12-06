# frozen_string_literal: true

module Hacsler
  Release = Data.define(:tag, :assets, :tarball_url) do
    def self.from_octokit(release)
      assets = release.assets.to_h { |asset| [asset.name, asset.browser_download_url] }
      new(tag: release.tag_name, assets: assets, tarball_url: release.tarball_url)
    end

    def asset_url(name)
      assets[name]
    end
  end
end
