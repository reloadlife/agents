MODULE   := github.com/reloadlife/agents
VERSION  ?= $(shell git describe --tags --always --dirty 2>/dev/null || echo dev)
COMMIT   ?= $(shell git rev-parse --short HEAD 2>/dev/null || echo none)
DATE     ?= $(shell date -u +%Y-%m-%dT%H:%M:%SZ)
LDFLAGS  := -s -w -X main.version=$(VERSION) -X main.commit=$(COMMIT) -X main.date=$(DATE)
PREFIX   ?= $(HOME)/.local
# Packaging root (empty for normal installs). Example: make install DESTDIR=/tmp/pkg PREFIX=/usr/local
DESTDIR  ?=
BINDIR   := $(DESTDIR)$(PREFIX)/bin
MANDIR   := $(DESTDIR)$(PREFIX)/share/man
MAN1DIR  := $(MANDIR)/man1
MAN5DIR  := $(MANDIR)/man5
MAN7DIR  := $(MANDIR)/man7
MAN8DIR  := $(MANDIR)/man8
MANPAGES := man/agentsctl.1 man/agentsd.8 man/agents.7 man/agentsd.service.5

# Local (non-root) systemd --user unit + config under $HOME.
# Set SYSTEMD_USER=0 to skip. Set SYSTEMD_ENABLE=1 to enable --now after install.
SYSTEMD_USER    ?= 1
SYSTEMD_ENABLE  ?= 0
XDG_CONFIG_HOME ?= $(HOME)/.config
XDG_DATA_HOME   ?= $(HOME)/.local/share
SYSTEMD_USER_DIR := $(DESTDIR)$(XDG_CONFIG_HOME)/systemd/user
AGENTSD_CONFDIR  := $(DESTDIR)$(XDG_CONFIG_HOME)/agentsd
AGENTSD_DATADIR  := $(DESTDIR)$(XDG_DATA_HOME)/agents

.PHONY: all build web man install install-systemd uninstall help test fmt vet tidy clean run-daemon smoke release-check

all: build

help:
	@echo "Targets:"
	@echo "  make build       Build bin/agentsd and bin/agentsctl"
	@echo "  make man         Generate man pages from man/*.scd (needs scdoc)"
	@echo "  make install     Build and install binaries, man pages, local systemd user unit"
	@echo "  make install-systemd  Install/update only the user unit + config dirs"
	@echo "  make uninstall   Remove installed binaries, man pages, and user unit"
	@echo "  make web         Rebuild embedded browser UI (bun or npm)"
	@echo "  make test        Run unit tests"
	@echo "  make clean       Remove bin/, dist/, .jobs/"
	@echo ""
	@echo "Variables:"
	@echo "  PREFIX=$(PREFIX)"
	@echo "  DESTDIR=$(DESTDIR)   (optional packaging root)"
	@echo "  BINDIR=$(BINDIR)"
	@echo "  MANDIR=$(MANDIR)"
	@echo "  SYSTEMD_USER=$(SYSTEMD_USER)   (1=install user unit, 0=skip)"
	@echo "  SYSTEMD_ENABLE=$(SYSTEMD_ENABLE) (1=systemctl --user enable --now)"

# Rebuild embedded browser UI (requires bun or npm). Output: internal/webui/dist
web:
	@if command -v bun >/dev/null 2>&1; then \
	  cd web && bun install && bun run build; \
	elif command -v npm >/dev/null 2>&1; then \
	  cd web && npm install && npm run build; \
	else \
	  echo "need bun or npm to build web UI"; exit 1; \
	fi

build:
	mkdir -p bin
	@test -f internal/webui/dist/index.html || { echo "missing internal/webui/dist — run: make web"; exit 1; }
	go build -ldflags "$(LDFLAGS)" -o bin/agentsd ./cmd/agentsd
	go build -ldflags "$(LDFLAGS)" -o bin/agentsctl ./cmd/agentsctl

# Regenerate committed man pages from scdoc sources (optional; requires scdoc).
man: $(MANPAGES)

man/%.1: man/%.1.scd
	scdoc < $< > $@

man/%.5: man/%.5.scd
	scdoc < $< > $@

man/%.7: man/%.7.scd
	scdoc < $< > $@

man/%.8: man/%.8.scd
	scdoc < $< > $@

install: build
	mkdir -p "$(BINDIR)" "$(MAN1DIR)" "$(MAN5DIR)" "$(MAN7DIR)" "$(MAN8DIR)"
	install -m 755 bin/agentsd bin/agentsctl "$(BINDIR)/"
	install -m 644 man/agentsctl.1 "$(MAN1DIR)/"
	install -m 644 man/agentsd.service.5 "$(MAN5DIR)/"
	install -m 644 man/agents.7 "$(MAN7DIR)/"
	install -m 644 man/agentsd.8 "$(MAN8DIR)/"
	@echo "installed to $(BINDIR)"
	@echo "man pages: $(MAN1DIR)/agentsctl.1 $(MAN5DIR)/agentsd.service.5 $(MAN7DIR)/agents.7 $(MAN8DIR)/agentsd.8"
ifneq ($(SYSTEMD_USER),0)
	@$(MAKE) --no-print-directory install-systemd
endif

# Local systemd --user unit + starter config (idempotent; never overwrites env).
install-systemd:
	@mkdir -p "$(SYSTEMD_USER_DIR)" "$(AGENTSD_CONFDIR)" "$(AGENTSD_DATADIR)"
	install -m 644 deploy/agentsd.user.service "$(SYSTEMD_USER_DIR)/agentsd.service"
	@if [ ! -f "$(AGENTSD_CONFDIR)/config.toml" ]; then \
	  install -m 644 config.example.toml "$(AGENTSD_CONFDIR)/config.toml"; \
	  echo "wrote starter config $(AGENTSD_CONFDIR)/config.toml (edit workspace_root / allow.paths)"; \
	else \
	  echo "kept existing $(AGENTSD_CONFDIR)/config.toml"; \
	fi
	@if [ ! -f "$(AGENTSD_CONFDIR)/env" ]; then \
	  umask 077; \
	  if command -v openssl >/dev/null 2>&1; then \
	    echo "AGENTSD_TOKEN=$$(openssl rand -hex 32)" > "$(AGENTSD_CONFDIR)/env"; \
	  else \
	    echo "AGENTSD_TOKEN=dev-$$(od -An -N16 -tx1 /dev/urandom | tr -d ' \\n')" > "$(AGENTSD_CONFDIR)/env"; \
	  fi; \
	  chmod 600 "$(AGENTSD_CONFDIR)/env"; \
	  echo "wrote $(AGENTSD_CONFDIR)/env (mode 600) with a new AGENTSD_TOKEN"; \
	else \
	  echo "kept existing $(AGENTSD_CONFDIR)/env"; \
	fi
	@if [ -z "$(DESTDIR)" ] && command -v systemctl >/dev/null 2>&1; then \
	  systemctl --user daemon-reload 2>/dev/null || true; \
	  if [ "$(SYSTEMD_ENABLE)" = "1" ]; then \
	    systemctl --user enable --now agentsd; \
	    echo "enabled and started systemd --user unit agentsd.service"; \
	  else \
	    echo "systemd user unit: $(SYSTEMD_USER_DIR)/agentsd.service"; \
	    echo "  next: edit $(AGENTSD_CONFDIR)/config.toml"; \
	    echo "        systemctl --user enable --now agentsd"; \
	    echo "  docs: man agentsd.service"; \
	  fi; \
	else \
	  echo "systemd user unit installed to $(SYSTEMD_USER_DIR)/agentsd.service"; \
	fi

uninstall:
	@if [ -z "$(DESTDIR)" ] && command -v systemctl >/dev/null 2>&1 && [ "$(SYSTEMD_USER)" != "0" ]; then \
	  systemctl --user disable --now agentsd 2>/dev/null || true; \
	  systemctl --user daemon-reload 2>/dev/null || true; \
	fi
	rm -f "$(BINDIR)/agentsd" "$(BINDIR)/agentsctl"
	rm -f "$(MAN1DIR)/agentsctl.1" "$(MAN5DIR)/agentsd.service.5" "$(MAN7DIR)/agents.7" "$(MAN8DIR)/agentsd.8"
	rm -f "$(SYSTEMD_USER_DIR)/agentsd.service"
	@echo "removed binaries, man pages, and systemd user unit"
	@echo "note: left $(AGENTSD_CONFDIR) and $(AGENTSD_DATADIR) in place (config/data)"

test:
	go test ./...

# Requires tmux; used by CI
test-integration:
	go test -tags=integration -count=1 -timeout 2m ./internal/session/

fmt:
	gofmt -w $$(find . -name '*.go' -not -path './.git/*')

vet:
	go vet ./...

tidy:
	go mod tidy

clean:
	rm -rf bin dist .jobs

# Local smoke (requires tmux for session tests)
run-daemon: build
	mkdir -p .jobs
	AGENTSD_TOKEN=$${AGENTSD_TOKEN:-dev-token} \
	  ./bin/agentsd serve --config config.example.toml

smoke: build
	@AGENTSD_TOKEN=dev-token ./bin/agentsd serve --config config.example.toml & echo $$! > /tmp/agentsd-smoke.pid; \
	sleep 0.5; \
	./bin/agentsctl --url http://127.0.0.1:8787 --token dev-token status >/dev/null && \
	./bin/agentsctl --url http://127.0.0.1:8787 --token dev-token agents >/dev/null && \
	curl -sf http://127.0.0.1:8787/ | grep -qi html && \
	curl -sf -o /dev/null -w "%{http_code}" -H "Authorization: Bearer dev-token" http://127.0.0.1:8787/v1/sessions | grep -q 200 && \
	echo "smoke ok"; \
	kill $$(cat /tmp/agentsd-smoke.pid) 2>/dev/null || true

release-check: vet test build
	@echo "version=$(VERSION) ok"
