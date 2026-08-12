agentsd.service(5)

# NAME

agentsd.service - systemd user unit for the agentsd control plane

# SYNOPSIS

	~/.config/systemd/user/agentsd.service

	systemctl --user status agentsd
	systemctl --user enable --now agentsd
	journalctl --user -u agentsd -f

# DESCRIPTION

*agentsd.service* is a *systemd --user* unit that runs *agentsd*(8) for the
logged-in user without root. The unit file is installed by *make install*
from _deploy/agentsd.user.service_ into the user unit directory.

The service:

- loads secrets from _%h/.config/agentsd/env_ (_EnvironmentFile=-..._)
- starts _%h/.local/bin/agentsd serve --config %h/.config/agentsd/config.toml_
- uses _WorkingDirectory=%h/.local/share/agents_
- sets _KillMode=process_ so restarting the unit does not kill the shared
  *tmux*(1) server that hosts agent sessions

# INSTALLATION

From a source checkout (default non-root prefix _~/.local_):

	make install

This installs:

- binaries to _~/.local/bin_
- man pages under _~/.local/share/man_
- this unit to _~/.config/systemd/user/agentsd.service_
- config/data directories under _~/.config/agentsd_ and _~/.local/share/agents_
- a starter _config.toml_ (from the example) and _env_ token file when missing

Then review config and start:

	# edit ~/.config/agentsd/config.toml  (workspace_root, allow.paths, agents)
	systemctl --user daemon-reload   # already attempted by make install
	systemctl --user enable --now agentsd
	loginctl enable-linger "$USER"   # optional: keep running after logout

Skip unit install:

	make install SYSTEMD_USER=0

Force reinstall of unit/config templates (does not overwrite existing env):

	make install SYSTEMD_USER=1

# UNIT SETTINGS

Key fields in the installed unit:

*EnvironmentFile=-%h/.config/agentsd/env*
	Optional file of _KEY=value_ lines. Typically _AGENTSD_TOKEN=..._.
	The leading _-_ means a missing file is not a hard failure (the daemon
	may still refuse unauthenticated clients).

*ExecStart=*
	_%h/.local/bin/agentsd serve --config %h/.config/agentsd/config.toml_

*PATH*
	Includes _%h/.local/bin_ and common agent install locations so CLIs
	installed for the user are visible.

*DISPLAY=:99*
	Default for headed Playwright via Xvfb when that stack is set up.
	Override in a drop-in if your display differs.

*KillMode=process*
	Only *agentsd* is signaled on stop/restart; agent tmux sessions survive.

# DROP-IN OVERRIDES

Create:

	~/.config/systemd/user/agentsd.service.d/override.conf

Example drop-in contents (literal lines):

	\[Service]
	Environment=DISPLAY=:0
	Environment=PATH=%h/.local/bin:%h/.cargo/bin:/usr/bin

Then:

	systemctl --user daemon-reload
	systemctl --user restart agentsd

# FILES

_~/.config/systemd/user/agentsd.service_
	Installed unit.

_~/.config/agentsd/config.toml_
	Daemon configuration.

_~/.config/agentsd/env_
	Secrets (_AGENTSD_TOKEN_, mode _0600_ recommended).

_~/.local/share/agents/_
	Working directory / data root for a typical user install.

_deploy/agentsd.user.service_
	Unit template in the source tree.

# SEE ALSO

*agentsd*(8), *agentsctl*(1), *agents*(7), *systemctl*(1), *systemd.unit*(5)

docs/INSTALL.md in the source tree.

# AUTHORS

Maintained by the agents project contributors.
