# hacsler

> HACS without the hassle: Home Assistant custom components from GitHub in one command.

Installs and updates Home Assistant custom integrations, cards and themes straight from GitHub releases,
as plain files in your config directory, with no HACS or Marketplace.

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

## What it does

- Installs integrations into `custom_components/`, cards into `www/community/`
  and themes into `themes/`, all from the latest GitHub release of each repo.
- Remembers what it installed and skips anything that's already current.
- Shows which packages have newer releases (`outdated`), with an exit code you can script against.
- Runs security checks on what you installed: bandit on the integrations' Python code,
  pip-audit on their pinned dependencies, and trivy on the Docker images in your compose file.
- Keeps going when one package fails and tells you which one at the end.
- Falls back to the default branch for repos that don't publish releases.
- Progress bar and readable tables in the terminal.

## Install

On Raspberry Pi OS / Debian:

```bash
sudo apt install -y ruby ruby-dev ruby-bundler build-essential
cd hacsler
bundle config set --local path vendor/bundle
bundle config set --local without development
bundle install
```
 
Needs Ruby 3.2+. Don't use `sudo` for `bundle install`.

## Use

```bash
bundle exec exe/hacsler install ../config     # install or update everything
bundle exec exe/hacsler outdated ../config    # see what has newer releases
bundle exec exe/hacsler audit ../config       # security checks
```

Then `docker compose restart homeassistant`.

`CONFIG_DIR` is optional. It is resolved in this order (the first dir containing `configuration.yaml` wins):

1. the command argument
2. `$HACSLER_CONFIG`
3. `config_dir` in `~/.config/hacsler/config.yml` (`$XDG_CONFIG_HOME` is honored); `hacsler init CONFIG_DIR` writes it
4. `./config`

`audit` looks for the compose file next to the config dir, trying `compose.yaml`, `compose.yml`,
`docker-compose.yaml`, `docker-compose.yml` in that order. Override with `-c/--compose`,
`$HACSLER_COMPOSE` or `compose` in the settings file (priority in that order).
`packages` in the settings file overrides the bundled `packages.yml` (`-p/--packages` wins over it).

`install` skips anything that's already current; pass `--force` to reinstall.
`outdated` exits with 1 when there are updates, so it works well in a weekly cron job.
`audit` runs [bandit](https://bandit.readthedocs.io), [pip-audit](https://pypi.org/project/pip-audit/)
and [trivy](https://trivy.dev) if they're installed and skips the ones that aren't.

`audit` options:

- `--only bandit,pip-audit` runs just those tools; `--skip trivy` leaves some out (the two are mutually exclusive).
- `--details` adds a table of every finding: tool, integration, rule, severity, `file:line`.
  For pip-audit and trivy the "integration" column holds the package or image.
- The spinner shows which check is running right now.

Set `GITHUB_TOKEN` if you hit the GitHub API limit (60 requests/hour without one).

## packages.yml

```yaml
integrations:
  amitfin/oref_alert: oref_alert      # repo: folder in custom_components/
cards:
  piitaya/lovelace-mushroom: mushroom.js
themes:
  - piitaya/lovelace-mushroom-themes
```

Cards still need to be listed under `lovelace: resources` in `configuration.yaml`
(`/local/community/<file>.js`, type `module`).

Installed versions are tracked in `<config>/.hacsler.lock.yml`.

## Development

```bash
bundle exec rake    # tests + rubocop
```

