agentsd(8)

# NAME

agentsd - remote control plane daemon for AI coding CLIs

# SYNOPSIS

*agentsd* *serve* *--config* _path_

*agentsd* *update* [options]

*agentsd* *version*

*agentsd* *help*

# DESCRIPTION

*agentsd* is the server component of *agents*. It runs on a machine that has
AI coding CLIs installed (for example Claude Code, Grok, Codex, OpenCode, or
Cursor Agent) and:

- exposes an HTTP REST API and WebSocket full-PTY bridge
- supervises interactive agent sessions inside *tmux*(1)
- optionally serves an embedded multi-tab browser UI
- enforces a workspace path allowlist and bearer-token authentication

Clients such as *agentsctl*(1) attach over the network without requiring SSH
for day-to-day use (SSH remains an optional fallback).

# COMMANDS

*serve* *--config* _path_
	Load configuration from _path_ and start the HTTP server. The listen
	address, workspace root, agent binary map, auth, memory, recording, and
	related options come from the TOML config (see *CONFIGURATION*).

*update* [*--check*] [*--force*] [*--version* _tag_] [*--all*]
	Self-update the *agentsd* binary from GitHub Releases.

	*--check*
		Only report whether a newer release exists.

	*--force*
		Reinstall even if already on the latest version.

	*--version* _tag_
		Install a specific release tag (for example _v0.8.12_).

	*--all*
		Also update *agentsctl* if it is installed next to this binary.

*version*
	Print version, commit, and build date.

*help*
	Show a short usage summary.

# OPTIONS

For *serve*:

*--config* _path_
	Path to the server _config.toml_. There is no long-running default that
	is safe for production; copy and edit an example config first.

# CONFIGURATION

Recommended user (non-root) layout:

_~/.config/agentsd/config.toml_
	Main server configuration (listen address, workspace_root, allow.paths,
	agent binaries, sessions, memory, web UI, ...).

_~/.config/agentsd/env_
	Environment file for secrets, typically:

		AGENTSD_TOKEN=<random 32+ byte hex>

	Load with systemd _EnvironmentFile=_ or _set -a; source ...; set +a_ before
	starting *agentsd*.

System-wide layout (optional):

_/etc/agentsd/config.toml_, _/etc/agentsd/env_

Example config is shipped as _config.example.toml_ in the source tree and
release tarballs. Important settings include:

*listen*
	HTTP bind address. Prefer _127.0.0.1:8787_ plus a tunnel; use _0.0.0.0_
	only on a trusted network.

*workspace_root*
	Absolute path under which agent sessions may operate.

*[allow].paths*
	Allowlisted relative paths (and globs) under the workspace root.

*[agents.\*].bin*
	Names of agent CLIs on *PATH*.

*[web]*
	Embedded UI toggle and related options.

*[sessions]*
	Recording, display (e.g. Xvfb), and session defaults.

# ENVIRONMENT

*AGENTSD_TOKEN*
	Primary bearer token accepted by the API (unless renamed via
	_auth.bearer_env_ in config). Required for all _/v1/\*_ routes.

Additional tokens and trusted-header auth may be configured in the TOML file.
See *SECURITY.md* in the project repository.

# FILES

_~/.config/agentsd/config.toml_
	User unit configuration.

_~/.config/agentsd/env_
	User secrets (_AGENTSD_TOKEN_, ...). Mode should be _0600_.

_~/.local/share/agents/_
	Typical data root (jobs directory, memory DB, recordings) when configured
	for a non-root install.

_/etc/agentsd/config.toml_, _/etc/agentsd/env_
	System install paths.

# SIGNALS

*SIGINT*, *SIGTERM*
	Graceful shutdown of the HTTP server and background managers. Deployed
	systemd units should use _KillMode=process_ so a service restart does not
	kill the shared *tmux* server that hosts agent sessions.

# SECURITY

The bearer token is effectively *remote interactive access* to agent tools on
the host. Prefer localhost plus Tailscale, Cloudflare Tunnel + Access, or a
similar private path. Keep the workspace allowlist tight. Session recording is
opt-in and can store full TTY scrollback including secrets typed into agents.

# EXAMPLES

Local install (binaries, man pages, systemd --user unit, starter config):

	make install
	# edit ~/.config/agentsd/config.toml
	systemctl --user enable --now agentsd
	journalctl --user -u agentsd -f

Skip the user unit:

	make install SYSTEMD_USER=0

Install and enable in one step:

	make install SYSTEMD_ENABLE=1

Foreground serve without systemd:

	set -a; source ~/.config/agentsd/env; set +a
	agentsd serve --config ~/.config/agentsd/config.toml

Self-update:

	agentsd update
	agentsd update --check

# SEE ALSO

*agentsctl*(1), *agentsd.service*(5), *agents*(7), *tmux*(1), *systemctl*(1)

Install and deploy guide: docs/INSTALL.md in the source tree.++
Project: https://github.com/reloadlife/agents

# AUTHORS

Maintained by the agents project contributors.
