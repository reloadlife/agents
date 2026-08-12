# Install & deploy

## Quick install (prebuilt)

```bash
curl -fsSL https://raw.githubusercontent.com/reloadlife/agents/main/scripts/install.sh | bash
# → ~/.local/bin/{agentsd,agentsctl}
# pin a tag:  VERSION=v0.8.11 bash …
# force build: SOURCE=1 bash …
```

Release assets: `agents_${ver}_${os}_${arch}.tar.gz` on
[GitHub Releases](https://github.com/reloadlife/agents/releases)
(legacy `local-agents_*` names still published for older scripts).

## Install paths

| Layout | Binaries | Config / env | Unit |
|--------|----------|--------------|------|
| **User (recommended)** | `~/.local/bin` | `~/.config/agentsd/config.toml` + `env` | `deploy/agentsd.user.service` → `~/.config/systemd/user/` |
| **System** | `/usr/local/bin` | `/etc/agentsd/config.toml` + `/etc/agentsd/env` | `deploy/agentsd.service` → `/etc/systemd/system/` |

User install needs no root for the daemon. System install is for a dedicated
service account or multi-host packaging; still prefer a non-root `User=` in the unit.

## From source

```bash
git clone https://github.com/reloadlife/agents.git
cd agents
make web          # if changing web/; committed dist is enough for Go-only
make test && make build
make install      # binaries + man pages + local systemd --user unit + starter config
# or: make install SYSTEMD_ENABLE=1   # also enable --now
# or: make install SYSTEMD_USER=0     # skip systemd / config seeding
# or: PREFIX=/usr/local sudo make install SYSTEMD_USER=0
# man: agentsctl(1) agentsd(8) agentsd.service(5) agents(7)
# regenerate man from scdoc: make man
```

## Non-root install (recommended)

Run `agentsd` as your own user with a **systemd user unit** — no root daemon, configs under `$HOME`.

```bash
make install
# installs:
#   ~/.local/bin/{agentsd,agentsctl}
#   ~/.local/share/man/man{1,5,7,8}/...
#   ~/.config/systemd/user/agentsd.service
#   ~/.config/agentsd/config.toml   (from example, if missing)
#   ~/.config/agentsd/env           (new AGENTSD_TOKEN, if missing)
#   ~/.local/share/agents/

# edit workspace_root, allow.paths, agents.*, jobs_dir in:
#   ~/.config/agentsd/config.toml

systemctl --user enable --now agentsd
# optional: survive logout
loginctl enable-linger "$USER"

# client (same machine or remote)
agentsctl config init
# url = "http://127.0.0.1:8787"
# token = <same value as AGENTSD_TOKEN in ~/.config/agentsd/env>
agentsctl status
agentsctl            # opens TUI by default
```

See `man agentsd.service` and [deploy/agentsd.user.service](../deploy/agentsd.user.service).

## Server config (system-wide)

1. Copy [config.example.toml](../config.example.toml) → `/etc/agentsd/config.toml`
2. Set:
   - `workspace_root` — absolute path to your code tree  
   - `default_cwd` — usually `"."`  
   - `[allow].paths` — repos relative to workspace  
   - `[agents.*.bin]` — CLI names on `PATH`  
3. Token:

```bash
sudo mkdir -p /etc/agentsd
echo "AGENTSD_TOKEN=$(openssl rand -hex 32)" | sudo tee /etc/agentsd/env
sudo chmod 600 /etc/agentsd/env
```

4. Run:

```bash
# package install example
sudo install -m 755 bin/agentsd bin/agentsctl /usr/local/bin/
set -a; source /etc/agentsd/env; set +a
agentsd serve --config /etc/agentsd/config.toml
```

### systemd (system unit)

```bash
# prefer User= in deploy/agentsd.service rather than root
sudo cp deploy/agentsd.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now agentsd
```

Prefer a **dedicated user** (or the non-root user unit above) and `workspace_root` under that user’s home for anything beyond a single-admin lab box.

Units ship with **`KillMode=process`** so restarting agentsd does not kill agent tmux sessions. After upgrading units: `systemctl daemon-reload`.

## Client config

```bash
agentsctl config init
# ~/.config/agentsctl/config.toml
```

```toml
url = "http://127.0.0.1:8787"   # or LAN / Tailscale IP
token = "same-as-server"
# ssh_host only needed for --ssh fallback
```

## Networking patterns

| Pattern | `listen` | Client `url` |
|---------|----------|--------------|
| Same machine | `127.0.0.1:8787` | `http://127.0.0.1:8787` |
| Trusted LAN | `0.0.0.0:8787` | `http://server-lan-ip:8787` |
| Tailscale | `127.0.0.1` or tailnet IP | `http://100.x.y.z:8787` |
| Cloudflare Tunnel | `127.0.0.1:8787` | `https://agents-api.example.com` + Access |

## Update

Both binaries can self-update from [GitHub Releases](https://github.com/reloadlife/agents/releases):

```bash
# Mac / laptop client
agentsctl update              # install latest agentsctl over itself
agentsctl update --check      # only print whether an update exists
agentsctl update --version v0.8.11
agentsctl update --all        # also agentsd if sitting next to agentsctl

# Server daemon
agentsd update                # replace agentsd binary
agentsd update --all          # + agentsctl in the same bindir
# then restart:
systemctl --user restart agentsd
# or: sudo systemctl restart agentsd
```

Requires write access to the install path (`~/.local/bin` or `/usr/local/bin`).
Uses the same assets as `scripts/install.sh` (`agents_${ver}_${os}_${arch}.tar.gz`).

## Verify

```bash
curl -sS http://SERVER:8787/healthz
agentsctl status
agentsctl agents
agentsctl session start -a claude --open
```

## Security ops

Single-admin checklist (bind, token `600`, allowlist, recording off, Playwright
localhost, `KillMode=process`) and lab host pattern:
[SECURITY-OPS.md](./SECURITY-OPS.md). Policy overview: [SECURITY.md](../SECURITY.md).
