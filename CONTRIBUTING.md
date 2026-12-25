## Setting up a new instance

### Prerequisites

1. Install [Docker](https://docs.docker.com/engine/install/).

2. Authenticate with Docker Hub's hardened image container registry via `docker login dhi.io`.

3. Only to run `scripts/bootstrap-azure.sh`: install the [Azure CLI](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli) on the host.

4. Only to run `tofu plan` or `tofu apply`: install the Azure CLI, and [OpenTofu](https://opentofu.org/docs/intro/install/) at the exact version in `infra/versions.tf`. `./scripts/check-config.sh` doesn't need either, because it runs OpenTofu in a container.

### Steps

1. Clone the repository.

2. Create a `.env` file in the project root. You may copy `.env.development`.

3. Create the Grafana admin password file, once per clone, from the project root:

   ```bash
   openssl rand -base64 32 > .grafana_admin_password.txt
   ```

   Git ignores this file. If you want it elsewhere, set `GRAFANA_ADMIN_PASSWORD_FILE` in `.env`. Grafana doesn't run as your user, so its container user must be able to read the file.

4. Run `docker compose up -d` from the project root. **DO NOT** run `docker compose down` with the `-v` flag.

5. Open the dashboard at `http://<HOST_IP>:<GRAFANA_PORT>/d/imperial-doc-services` (by default <http://127.0.0.1:3000/d/imperial-doc-services>). Viewing needs no login, but editing does (see [Dashboards](#dashboards)). Prometheus has no login at all, so keep `HOST_IP` on localhost.

## Development

### Blackbox

In [config.dev.yml](./src/blackbox/config.dev.yml), set the `User-Agent` header to `doc-status-dev-<shortcode>`.

### Dashboards

The dashboard files in `src/grafana/dashboards/` are the source of truth. Grafana loads them on start and rescans them every 10 seconds. Its own database is only a scratch buffer.

To change a dashboard, follow *save → export → commit*:

1. Log in at `http://<HOST_IP>:<GRAFANA_PORT>/login` as `admin`, with the password in `.grafana_admin_password.txt`. Without a login you are a Viewer, who can't save changes.

2. Edit the dashboard in the Grafana UI and save it.

3. Run `./scripts/export-dashboards.sh` from the project root, with the stack up. It needs no password, because a Viewer can read dashboards. It overwrites the files in `src/grafana/dashboards/` with what Grafana holds.

4. Check `git diff`, then commit.

Export before anything recreates the Grafana container, because Grafana keeps no volume and **an unexported save is lost** on:

- `./scripts/run-tests.sh` (and so the pre-push hook)
- `docker compose down`
- `docker compose up -d` after a change to `compose.yaml` or `.env`

The dashboard files are always the export script's output. **Never hand-edit or reformat them**: the tests check that an export of the freshly provisioned dashboards matches the committed files byte for byte.

If a dashboard file fails to load, Grafana keeps serving the last version that loaded and shows no error in the UI. Watch for errors with `docker compose logs -f grafana | grep provisioning.dashboard`.

### Recording rules

Recording rules live in `src/prometheus/rules/`, which Compose mounts at `/etc/prometheus/rules/`. Their `promtool test rules` unit tests live in `test/prometheus/`, and `./scripts/check-config.sh` runs them. Per-Day rules follow [ADR-0005](https://github.com/szeyoong-low/project-99/wiki/ADR-0005-Daily-series-per-London-day):

- `london-time.yml` holds the London Day start. Every per-Day rule reads it.
- `london-day.yml` holds the per-Day rules. They must not use the `@` modifier, and the config check fails if they do.
- Don't change a deployed rule's expression in place. Give the changed rule a new name, and backfill it.

New rules only record from the moment Prometheus loads them. To fill them in from the raw Probe results already stored, run `./scripts/backfill-rules.sh` from the project root, with the stack up. Run it at least 3 hours after adding or renaming a rule. Backfilling the last 3 hours isn't safe: Prometheus still holds them in memory, and on its next start it drops any in-memory samples older than the newest block's end, raw Probes included ([tsdb/db.go](https://raw.githubusercontent.com/prometheus/prometheus/v3.17.0/tsdb/db.go)). Prometheus's [Storage](https://prometheus.io/docs/prometheus/latest/storage/#backfilling-from-openmetrics-format) docs give this warning only for OpenMetrics backfills, but rule backfills write blocks the same way. So until then the script backfills nothing and tells you when to re-run. It backfills a whole rule file at a time, so a new rule in an existing file is filled in, and the file's other rules are written again over the same range, which Prometheus merges. It backfills `london-time.yml` first, then every other rule file. It is safe to re-run, and skips a file whose rules all reach back to the first Probe. `./scripts/run-tests.sh` runs it too.

The script doesn't look for holes inside a rule's history. If a run fails partway, read the comment at the top of the script before re-running: it can leave a hole that a re-run skips, and the comment says how to fill it.

### Infrastructure

`infra/` holds Production's Azure resources, one file per part. To see what a change would do, log in with `az login`, then from `infra/`:

```bash
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
tofu init
tofu plan
```

Read the plan before any `tofu apply`. Any edit to `cloud-init.yml` replaces the VM. That takes Production down for a few minutes, but keeps the data disk and the IP address.

### Deployment

Merging to `master` deploys to Production, with no manual steps. `.github/workflows/deploy.yml` runs `tofu apply`, then deploys the merged commit to the VM. The apply runs without asking, so run `tofu plan` before you merge a change to `infra/`.

The pipeline relies on these settings, made by hand in the GitHub UI:

- **The `production` environment** (Settings → Environments) allows deployments only from `master`. Azure trusts only jobs that use this environment, so no pull request or other branch can deploy.
- **The `AZURE_CLIENT_ID`, `AZURE_TENANT_ID` and `AZURE_SUBSCRIPTION_ID` variables** (Settings → Secrets and variables → Actions → Variables) identify the deploy identity. They are not secrets.
- **The `lint-and-test` check** from `.github/workflows/ci.yml` must pass before a pull request can merge into `master` (Settings → Rules → Rulesets → `prod protection`). If you rename that job, update the ruleset too, or pull requests will wait forever for the old name.

### Git hooks

Before each push, a hook checks the config and runs the integration tests. It is managed by [lefthook](https://lefthook.dev/).

1. [Install lefthook](https://lefthook.dev/install/).

2. Run `lefthook install` from the project root, once per clone.

To skip the hook for one push, run `LEFTHOOK=0 git push`.

### Coding agents

1. Install the plugin for [Matt Pocock's skills](https://github.com/mattpocock/skills). **DO NOT** run `/setup-matt-pocock-skills`.

2. If not using Claude Code, run `cp CLAUDE.md AGENTS.md`.

### Linting

Run `./scripts/check-config.sh` from the project root.

### Testing

Run `./scripts/run-tests.sh` from the project root.
