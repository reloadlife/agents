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
MAN7DIR  := $(MANDIR)/man7
MAN8DIR  := $(MANDIR)/man8
MANPAGES := man/agentsctl.1 man/agentsd.8 man/agents.7

.PHONY: all build web man install uninstall help test fmt vet tidy clean run-daemon smoke release-check

all: build

help:
	@echo "Targets:"
	@echo "  make build       Build bin/agentsd and bin/agentsctl"
	@echo "  make man         Generate man pages from man/*.scd (needs scdoc)"
	@echo "  make install     Build and install binaries + man pages"
	@echo "  make uninstall   Remove installed binaries and man pages"
	@echo "  make web         Rebuild embedded browser UI (bun or npm)"
	@echo "  make test        Run unit tests"
	@echo "  make clean       Remove bin/, dist/, .jobs/"
	@echo ""
	@echo "Variables:"
	@echo "  PREFIX=$(PREFIX)"
	@echo "  DESTDIR=$(DESTDIR)   (optional packaging root)"
	@echo "  BINDIR=$(BINDIR)"
	@echo "  MANDIR=$(MANDIR)"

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

man/%.7: man/%.7.scd
	scdoc < $< > $@

man/%.8: man/%.8.scd
	scdoc < $< > $@

install: build
	mkdir -p "$(BINDIR)" "$(MAN1DIR)" "$(MAN7DIR)" "$(MAN8DIR)"
	install -m 755 bin/agentsd bin/agentsctl "$(BINDIR)/"
	install -m 644 man/agentsctl.1 "$(MAN1DIR)/"
	install -m 644 man/agents.7 "$(MAN7DIR)/"
	install -m 644 man/agentsd.8 "$(MAN8DIR)/"
	@echo "installed to $(BINDIR)"
	@echo "man pages: $(MAN1DIR)/agentsctl.1 $(MAN7DIR)/agents.7 $(MAN8DIR)/agentsd.8"

uninstall:
	rm -f "$(BINDIR)/agentsd" "$(BINDIR)/agentsctl"
	rm -f "$(MAN1DIR)/agentsctl.1" "$(MAN7DIR)/agents.7" "$(MAN8DIR)/agentsd.8"
	@echo "removed from $(BINDIR) and man directories"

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
