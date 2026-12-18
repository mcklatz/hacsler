# hacsler

> HACS without the hassle: Home Assistant custom components from GitHub in one command.

Installs and updates Home Assistant custom integrations, cards and themes straight from GitHub releases,
as plain files in your config directory, with no HACS or Marketplace involved. It also compares versions and runs
security audits.

Built for **Home Assistant Container** (Docker), where there are no add-ons and keeping everything in files is simpler.

```
$ bundle exec exe/hacsler install ../config
▸ Installing 13 packages
[██████████████████████████████] 13/13 100%  lovelace-mushroom-themes
┌───────────────────┬─────────────┬────────────┬─────────────────┐
│ Package           │ Kind        │ Status     │ Version / error │
├───────────────────┼─────────────┼────────────┼─────────────────┤
│ oref_alert        │ integration │ installed  │ v3.2.1          │
│ mushroom.js       │ card        │ up to date │ v4.5.0          │
│ …                 │             │            │                 │
└───────────────────┴─────────────┴────────────┴─────────────────┘
✔ Done. Restart HA: docker compose restart homeassistant
```

## Features

- **install**: downloads the latest release of every package in `packages.yml`:
  integrations go to `custom_components/<domain>` (from a `<domain>.zip` release asset when the repository
  ships one, as HACS `zip_release` repositories such as Fluvy do, otherwise from the source tarball), cards to `www/community/<file>.js`,
  themes to `themes/<repo>`. Up-to-date packages are skipped (`--force` reinstalls everything).
- **outdated**: a table of installed version, latest version and status, based on release tags.
- **audit**: security checks:
  - [bandit](https://bandit.readthedocs.io): static analysis of the integrations' Python code;
  - [pip-audit](https://pypi.org/project/pip-audit/): known CVEs in the requirements from `manifest.json`
    (pinned versions `pkg==x.y.z` only);
  - [trivy](https://trivy.dev): HIGH/CRITICAL CVEs in the Docker images from `docker-compose.yml`.

  A missing tool is reported as "tool missing" with an install hint, and the other checks keep going.
- **list**: shows what `packages.yml` describes.

Installed versions are recorded in `<config>/.hacsler.lock.yml`.

## Requirements

- Ruby **>= 3.2** (Raspberry Pi OS on Debian 13 "trixie" ships 3.3; check with `ruby -v`)
- Ruby headers and a C toolchain: some dependencies (e.g. `json`) build native extensions
- Bundler
- For `audit` (optional): `pipx install bandit pip-audit`, and trivy per the
  [installation guide](https://trivy.dev/latest/getting-started/installation/)

## Installation (Raspberry Pi OS / Debian)

```bash
sudo apt install -y ruby ruby-dev ruby-bundler build-essential
cd ~/homeassistant/hacsler
bundle config set --local path vendor/bundle    # system gem dir is root-owned; keep gems local
bundle config set --local without development   # tests and rubocop are not needed on the Pi
bundle install                                  # no sudo
bundle exec exe/hacsler version                 # should print 0.6.0
```

### Troubleshooting

| Symptom | Fix |
|---|---|
| `mkmf.rb can't find header files for ruby` / json fails to build | `sudo apt install -y ruby-dev build-essential`, then `bundle install` again |
| `Bundler::PermissionError` / asks for sudo | don't use sudo; run `bundle config set --local path vendor/bundle` |
| Connection timeouts to `api.github.com` or `rubygems.org` | usually broken IPv4 routing on the host; check `curl -4 -I https://github.com` |
| `hacsler version` prints an older version | an old copy is installed or pushed; replace it with the current tree and re-run `bundle install` |

## Configuration

`CONFIG_DIR` is optional. hacsler looks for the Home Assistant config dir (the folder with `configuration.yaml`) in this order:

1. the command argument: `hacsler install /path/to/config`
2. the `HACSLER_CONFIG` environment variable
3. `config_dir` in `~/.config/hacsler/config.yml` (or `$XDG_CONFIG_HOME/hacsler/config.yml`)
4. `./config` in the current directory

Save it once with `hacsler init ~/homeassistant/config`. The settings file can also set `packages`
(path to `packages.yml`) and `compose` (path to `docker-compose.yml`); `--packages` and `--compose` still win.

```yaml
# ~/.config/hacsler/config.yml
config_dir: /home/mc_batz/homeassistant/config
packages: /home/mc_batz/homeassistant/packages.yml
compose: /home/mc_batz/homeassistant/docker-compose.yml
```

To run `hacsler` without `bundle exec`, install the gem for your user:

```bash
gem build hacsler.gemspec && gem install --user-install hacsler-*.gem
# add the user gem bin dir to PATH, e.g. in ~/.bashrc:
export PATH="$(ruby -e 'print Gem.user_dir')/bin:$PATH"
```

## Usage

Run commands from the `hacsler/` folder. `CONFIG_DIR` is the folder containing `configuration.yaml`.

```bash
bundle exec exe/hacsler list
bundle exec exe/hacsler install ../config            # install / update
bundle exec exe/hacsler install ../config --force    # reinstall everything
bundle exec exe/hacsler outdated ../config           # what can be updated
bundle exec exe/hacsler audit ../config              # compose file defaults to ../docker-compose.yml
bundle exec exe/hacsler audit ../config -c /path/to/docker-compose.yml
bundle exec exe/hacsler help install
```

After `install`, restart HA: `docker compose restart homeassistant`.

### Options

| Option | Commands | What it does |
|---|---|---|
| `-p, --packages PATH` | all | use another `packages.yml` |
| `-f, --force` | install | install even up-to-date packages |
| `-c, --compose PATH` | audit | path to `docker-compose.yml` |

### Exit codes

| Code | install | outdated | audit |
|---|---|---|---|
| 0 | everything installed | everything up to date | no issues found |
| 1 | some packages failed | updates available or packages missing | issues found |

Handy for cron: run `outdated` weekly and notify when it exits with 1.

### GitHub API rate limit

Without a token you get 60 requests per hour (enough for one run). With a token, 5000:

```bash
GITHUB_TOKEN=ghp_xxx bundle exec exe/hacsler outdated ../config
```

The token needs no scopes (public repos, read-only).

## packages.yml

```yaml
integrations:            # repo -> folder in custom_components/
  amitfin/oref_alert: oref_alert
cards:                   # repo -> .js file name
  piitaya/lovelace-mushroom: mushroom.js
themes:                  # repos with a themes/ folder
  - piitaya/lovelace-mushroom-themes
```

If a release has no attached `.js`, the card is looked up in the sources (`dist/`, `build/` or the root).
Split cards (an entry file that imports other `.js` files by `./`, `../` or `/local/community/` paths, e.g.
ha-sankey-chart 6.5+) get every imported file next to the entry. The list goes to `.hacsler.lock.yml` (`files:`);
on update, files the previous version listed and the new one no longer imports are removed. Other files are never touched.
If a repository has no releases, its default branch is used (version `HEAD`).

Remember to register the cards in `configuration.yaml`:

```yaml
lovelace:
  resource_mode: yaml
  resources:
    - url: /local/community/mushroom.js
      type: module
```

## Layout

```
exe/hacsler                    CLI entry point (Thor)
lib/hacsler/
├── cli.rb                     commands and options
├── commands/                  install, outdated, audit: what each command does
├── installers/                integration, card, theme: where and how files go
├── audit/                     bandit, pip_audit, trivy (shared Tool), sources, result
├── github.rb                  Octokit (releases) + Faraday (downloads, redirects, retries)
├── archive.rb                 in-memory archive: extract a folder, find a file
├── tarball.rb                 source .tar.gz (minitar)
├── zip_archive.rb             release .zip assets (rubyzip)
├── lockfile.rb                installed versions
├── version_check.rb           tag comparison (Gem::Version)
├── catalog.rb, package.rb     packages.yml -> Package
└── ui.rb                      pastel, tty-progressbar, tty-spinner, tty-table
```

Dependencies: octokit, faraday (+ follow_redirects, retry), minitar, rubyzip, thor, zeitwerk,
pastel, tty-progressbar, tty-spinner, tty-table, tty-command, tty-which.

## Development

```bash
bundle install
bundle exec rake          # tests (minitest) + rubocop
bundle exec rake test
bundle exec rubocop
```

Tests never touch the network: GitHub, external tools and output are replaced by fakes (`test/test_helper.rb`).

## CI and releases (GitHub Actions)

- **`.github/workflows/ci.yml`**: on pushes to `main` and on pull requests, runs rubocop (Ruby 3.4),
  tests on Ruby 3.2 / 3.3 / 3.4, and checks that the gem builds. Bundler caching comes from `ruby/setup-ruby`.
- **`.github/workflows/release.yml`**: on a `vX.Y.Z` tag, runs tests + rubocop, checks the tag against
  `Hacsler::VERSION`, runs `gem build`, and creates a GitHub Release with the `.gem` and generated release notes.
  Publishing to RubyGems is off. To enable it:
  1. on rubygems.org, add a Trusted Publisher for this repository (workflow `release.yml`, environment `rubygems`);
  2. in the repository: Settings → Environments → create `rubygems`;
  3. Settings → Variables → `RUBYGEMS_PUBLISH = true`.
- **`.github/dependabot.yml`**: weekly gem and action updates, grouped into one PR each.

Cutting a release:

```bash
# bump VERSION in lib/hacsler/version.rb and commit
git tag v0.4.0 && git push origin v0.4.0
```
