## Setting up a new instance

### Prerequisites

1. Install [Docker](https://docs.docker.com/engine/install/).

2. Authenticate with Docker Hub's hardened image container registry via `docker login dhi.io`.

### Steps

1. Clone the repository.

2. Create a `.env` file in the project root. You may copy `.env.example`.

3. Run `docker compose up -d` from the project root. **DO NOT** run `docker compose down` with the `-v` flag.

## Development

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
