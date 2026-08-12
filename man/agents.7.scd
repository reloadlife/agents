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

. Install *agentsd* and *agentsctl* (_make install_ or the release installer).
. Configure _~/.config/agentsd/config.toml_ and _AGENTSD_TOKEN_.
. Start *agentsd serve*.
. On the client: _agentsctl config init_, then _agentsctl_ (TUI) or
  _agentsctl session start -a claude --open_.

# SEE ALSO

*agentsctl*(1), *agentsd*(8)

https://github.com/reloadlife/agents
