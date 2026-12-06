# hacsler

> HACS without the hassle: Home Assistant custom components from GitHub in one command.

Installs and updates Home Assistant custom integrations, cards and themes straight from GitHub releases,
as plain files in your config directory, with no HACS or Marketplace involved.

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
  integrations go to `custom_components/<domain>`, cards to `www/community/<file>.js`,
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
- Bundler
- For `audit` (optional): `pipx install bandit pip-audit`, and trivy per the
  [installation guide](https://trivy.dev/latest/getting-started/installation/)

## Installation (Raspberry Pi)

```bash
sudo apt install -y ruby ruby-bundler
cd ~/homeassistant/hacsler
bundle config set --local path vendor/bundle
bundle config set --local without development   # tests and rubocop are not needed on the Pi
bundle install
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
├── commands/                  what each command does
├── installers/                integration, card, theme: where and how files go
├── audit/                     bandit, pip_audit, trivy (shared Tool), sources, result
├── github.rb                  Octokit (releases) + Faraday (downloads, redirects, retries)
├── tarball.rb                 .tar.gz extraction (minitar)
├── lockfile.rb                installed versions
├── version_check.rb           tag comparison (Gem::Version)
├── catalog.rb, package.rb     packages.yml -> Package
└── ui.rb                      pastel, tty-progressbar, tty-spinner, tty-table
```

## Development

```bash
bundle install
bundle exec rake          # tests (minitest) + rubocop
bundle exec rake test
bundle exec rubocop
```
