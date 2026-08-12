agentsctl(1)

# NAME

agentsctl - CLI and TUI client for the agents control plane

# SYNOPSIS

*agentsctl* [global options] [command] [args...]

*agentsctl*++
	With no command, opens the interactive TUI session picker.

# DESCRIPTION

*agentsctl* talks to an *agentsd*(8) server over HTTP and WebSocket. It is the
primary client for listing agents, starting interactive sessions, attaching a
full remote PTY, managing workspaces, and administering server-side helpers
(SSH keys, GitHub CLI accounts, memory, maps, and more).

The default mode is a *full remote TTY* (WebSocket PTY into a tmux session on
the server). That is intentionally *not* headless print/-p mode, which may
consume API credits depending on the agent CLI.

# GLOBAL OPTIONS

These flags may appear before the subcommand:

*-C*, *--config* _path_
	Path to the client config file (default: _~/.config/agentsctl/config.toml_).

*-u*, *--url* _url_
	Override the agentsd base URL (e.g. _http://127.0.0.1:8787_).

*-t*, *--token* _token_
	Override the bearer token used for API auth.

*--ssh*, *--ssh-host* _host_
	SSH host alias used only for the optional _session open --ssh_ fallback.

*-h*, *--help*
	Show a short usage summary.

*--version*
	Print version, commit, and build date.

# COMMANDS

## Interactive UX

*tui* | *ui*
	Open the Bubble Tea session picker (default when no command is given).

*web* | *browser*
	Open the embedded browser UI. Options include *--print* / *--no-open*
	(print URL only), *--no-auth* (omit token fragment), *--path* _path_,
	and *--check* / *--check=false*.

*doctor*
	Run client/server health checks.

*status*
	Show a host status panel. Supports *--json*.

## Catalog and workspaces

*agents*
	List configured agent CLIs and availability on the server.

*workspaces* | *ws*
	List allowlisted workspaces. Subcommand:

	*workspaces clone* _URL_ [*-name* _dir_] [*--fork*] [*--branch* _b_]
		Clone (or _gh fork_) a repository into the workspace root.

## Sessions (remote PTY)

*session* | *sessions*
	Manage interactive agent sessions:

	*start* *-a* _agent_ [options] [*--open*]
		Start a session for _claude_, _grok_, _codex_, _opencode_, _cursor_,
		etc. Common flags: *-r* / repo or cwd, worktree-related options,
		*--open* to attach immediately.

	*open* [_id_]
		Attach a full WebSocket PTY. Optional *--ssh* uses SSH + tmux attach.

	*list*
		List sessions.

	*kill* _id_
		Stop the agent process; the session may remain listed.

	*delete* _id_
		Stop and remove the session from the list.

	*resume* _id_
		Re-attach if the tmux session is alive; otherwise restart with
		agent-native resume when supported.

	*history* _id_
		Dump terminal scrollback / last snapshot.

	*prune*
		Remove exited sessions from the list.

## Server identities and GitHub

*ssh-keys* | *keys*
	*list* | *gen* _name_ | *show* _name_ | *delete* _name_ - manage
	server-side SSH key pairs (public metadata only via API).

*gh* | *github*
	*status* | *login* | *switch* | *logout* | *setup-git* - manage
	_gh_ CLI accounts on the server (tokens are write-only to the API).

## Maps, memory, context

*map* | *maps*
	*generate* | *show* | *status* with *-r* _cwd_ - project map under
	_.agents/PROJECT_MAP.md_ on the server.

*memory* | *mem*
	*index* | *search* with *-r* _cwd_ - FTS (and optional vector) memory.

*context* | *ctx*
	*status* | *ensure* | *pack* | *note* with *-r* _cwd_ - orientation
	manager for agent sessions.

## Other server features

*playwright* | *pw*
	*status* | *start* | *stop* | *restart* | *install* - headed browser
	helper control when configured on the server.

*templates* | *tpl*
	*list* | *save* | *start* | *delete* - session presets.

*recordings* | *rec*
	*list* | *show* | *snap* - pane archives when session recording is enabled.

*history search* _query_
	Search archived scrollback.

*dashboard*
	Workspace readiness cards.

*audit* [*--limit* _n_]
	Control-plane audit log tail.

*backup*
	*create* | *restore* - jobs_dir tarball backup/restore.

*skills install* *-r* _cwd_
	Write the project-map skill stub into a workspace.

*notify test*
	Fire a webhook test notification.

## Local / maintenance

*config*
	*init* | *path* | *show* - client configuration (no server required).

*update* [*--check*] [*--force*] [*--version* _tag_] [*--all*]
	Self-update agentsctl from GitHub Releases (optionally agentsd too).

*version*
	Print version information.

*help*
	Show usage.

# CONFIGURATION

Client settings live in:

	~/.config/agentsctl/config.toml

Typical keys:

	url = "http://127.0.0.1:8787"
	token = "<same as AGENTSD_TOKEN on the server>"

Environment overrides (when supported by the client):

*AGENTSCTL_URL*, *AGENTSCTL_TOKEN*, *AGENTSD_TOKEN*

Create a starter file with:

	agentsctl config init

# EXIT STATUS

*0*
	Success.

*non-zero*
	Usage error, network/auth failure, or command-specific error.

# ENVIRONMENT

*AGENTSCTL_URL*
	Base URL of agentsd.

*AGENTSCTL_TOKEN*, *AGENTSD_TOKEN*
	Bearer token for API authentication.

# FILES

_~/.config/agentsctl/config.toml_
	Client configuration.

# EXAMPLES

Initialize the client and check the server:

	agentsctl config init
	agentsctl doctor
	agentsctl status

Start Claude and attach the PTY:

	agentsctl session start -a claude --open

Open the TUI picker or browser UI:

	agentsctl
	agentsctl web

# SEE ALSO

*agentsd*(8), *agentsd.service*(5), *agents*(7), *tmux*(1)

Project documentation: https://github.com/reloadlife/agents

# AUTHORS

Maintained by the agents project contributors.
