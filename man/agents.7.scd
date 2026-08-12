agents(7)

# NAME

agents - remote control plane for AI coding CLIs

# DESCRIPTION

*agents* is a split control plane:

*agentsd*(8)
	Daemon on the machine that runs agent CLIs and *tmux*(1) sessions.
	Serves HTTP API, WebSocket PTY, and an optional browser UI.

*agentsctl*(1)
	CLI/TUI client on your laptop (or the same host). Starts and attaches
	sessions, manages workspaces, and administers server helpers.

Typical flow:

. Install with _make install_ (binaries, man pages, local *systemd --user*
  unit, starter config + token under _~/.config/agentsd_).
. Edit _~/.config/agentsd/config.toml_ (_workspace_root_, allowlist, agents).
. _systemctl --user enable --now agentsd_ (see *agentsd.service*(5)).
. On the client: _agentsctl config init_ (same token), then _agentsctl_
  (TUI) or _agentsctl session start -a claude --open_.

# SEE ALSO

*agentsctl*(1), *agentsd*(8), *agentsd.service*(5)

https://github.com/reloadlife/agents
