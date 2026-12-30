IMAGE ?= docker.io/runzhliu/deepseek-harness
GHCR_IMAGE ?= ghcr.io/runzhliu/deepseek-harness
DSH_VERSION ?= 0.4.1-alpha.1
IMAGE_VERSION ?= $(DSH_VERSION)-r1
NODE_IMAGE ?= docker.io/library/node:24.22.3-trixie
PNPM_VERSION ?= 10.15.1
DSH_MARKET_VERSION ?= 1.66.9
MARKET_IMAGE_VERSION ?= $(IMAGE_VERSION)-market.1
SUPERAGENT_IMAGE_VERSION ?= $(IMAGE_VERSION)-superagent.1
SUPERAGENT_REVISION ?= 6337fc823ce20251c8de8085948165c81aaa701e
BROWSER_PLUGIN_VERSION ?= 0.1.9
DSH_ALWAYS_ON_VERSION ?= 0.10.0
DSH_ALWAYS_ON_SHA256 ?= 2eb7e040f112a29933fceebb7621e48fe7f0d0c750fa473f9d78c7224ecfe434
GH_VERSION ?= 2.106.1
GH_AMD64_SHA256 ?= 1bbab1a7006c882dcfb729ea48dd592958b0a681b38da26692018f941955266d
GH_ARM64_SHA256 ?= b661012cb007e5bb27ddc95946c1a4280d266f93af0c99cae7623b7480b72024
GLAB_VERSION ?= 1.135.0
GLAB_AMD64_SHA256 ?= 45d86ac243d76370c5c9e0bcd7766e4fe3096b842a871acf0736d94c8a9a6536
GLAB_ARM64_SHA256 ?= 00420e2354523f5e587e45ee3b396a545d4cca3ab9f1c04b35b2ef5117c271e9
BWRAP_IMAGE_VERSION ?= $(IMAGE_VERSION)-bwrap.1
UNGOOGLED_CHROMIUM_VERSION ?= 152.0.7977.82-1
UNGOOGLED_CHROMIUM_AMD64_SHA256 ?= 2c6e464e030f87145e42553c5aa539f6e62163ce677d3eace3c51b4fcbd5e347
UNGOOGLED_CHROMIUM_ARM64_SHA256 ?= 1909f42dcc3661bc213f2cf3b5232a9d3c850913b36efa7267ed6499f6cbf87d
UNGOOGLED_IMAGE_VERSION ?= $(IMAGE_VERSION)-ungoogled.1
CADDY_VERSION ?= 2.11.4
CADDY_IMAGE ?= docker.io/library/caddy:$(CADDY_VERSION)-alpine
PODMAN ?= podman
PODMAN_COMPOSE ?= podman-compose
LAN_ENV_FILE ?= .env.lan
PLATFORMS ?= linux/amd64,linux/arm64

.PHONY: help build multiarch-build push pull ghcr-pull bwrap-build bwrap-push bwrap-pull bwrap-smoke bwrap-inspect ungoogled-build ungoogled-multiarch-build ungoogled-push ungoogled-pull ungoogled-smoke ungoogled-inspect market-build market-push market-pull up down logs lan-up lan-down lan-logs lan-smoke podman-up podman-down podman-logs podman-smoke compose-check helm-check plugin-check dockerhub-check version-check verify upstream-check smoke market-smoke inspect ghcr-inspect market-inspect

help:
	@echo "superagent-build Build the optional Super Agent prototype image (includes market)"
	@echo "superagent-smoke Verify setup defaults, authentication and persistence"
	@echo "superagent-up    Start its dedicated Compose project and volumes"
	@echo "build            Build the local platform image"
	@echo "multiarch-build  Build both release platforms without pushing"
	@echo "push             Build and push the versioned multi-platform image (or dispatch publish-dockerhub.yml)"
	@echo "pull             Pull the published image"
	@echo "ghcr-pull        Pull the GHCR mirror of the published image"
	@echo "bwrap-build      Build the opt-in bubblewrap sandbox variant"
	@echo "bwrap-push       Build and push its versioned multi-platform image"
	@echo "bwrap-smoke      Verify workspace writes and denial outside it"
	@echo "ungoogled-build  Build the privacy-focused Chromium variant"
	@echo "ungoogled-push   Build and push its versioned multi-platform image"
	@echo "ungoogled-smoke  Test Harness/noVNC and reject GCM port 5228 activity"
	@echo "market-build     Build the optional community-market image"
	@echo "market-push      Build and push its versioned multi-platform image"
	@echo "up/down/logs     Manage the Compose service"
	@echo "lan-up/down/logs Manage the opt-in HTTPS LAN gateway (LAN_ENV_FILE=.env.lan)"
	@echo "lan-smoke        Test the authenticated TLS LAN gateway end to end"
	@echo "podman-up/down   Manage the rootless Podman Compose deployment"
	@echo "podman-smoke     Test bind ownership, Web health, and loopback ports under rootless Podman"
	@echo "verify           Validate Compose and Helm rendering"
	@echo "plugin-check     Validate and dry-pack the browser plugin"
	@echo "dockerhub-check  Render and validate the Docker Hub overview"
	@echo "version-check    Verify pinned versions across build and deployment files"
	@echo "upstream-check   Compare the pinned DSH version with GitHub and npm"
	@echo "smoke            Exercise CLI, config, PTY, and Web startup"
	@echo "inspect          Inspect the remote multi-platform manifest"

build:
	docker build --pull --build-arg DSH_VERSION=$(DSH_VERSION) --build-arg IMAGE_VERSION=$(IMAGE_VERSION) --build-arg IMAGE_REVISION=$$(git describe --always --dirty) --build-arg NODE_IMAGE=$(NODE_IMAGE) --build-arg PNPM_VERSION=$(PNPM_VERSION) --build-arg DSH_ALWAYS_ON_VERSION=$(DSH_ALWAYS_ON_VERSION) --build-arg DSH_ALWAYS_ON_SHA256=$(DSH_ALWAYS_ON_SHA256) --tag $(IMAGE):$(IMAGE_VERSION) .

multiarch-build:
	docker buildx build --platform $(PLATFORMS) --build-arg DSH_VERSION=$(DSH_VERSION) --build-arg IMAGE_VERSION=$(IMAGE_VERSION) --build-arg IMAGE_REVISION=$$(git describe --always --dirty) --build-arg NODE_IMAGE=$(NODE_IMAGE) --build-arg PNPM_VERSION=$(PNPM_VERSION) --build-arg DSH_ALWAYS_ON_VERSION=$(DSH_ALWAYS_ON_VERSION) --build-arg DSH_ALWAYS_ON_SHA256=$(DSH_ALWAYS_ON_SHA256) --tag $(IMAGE):$(IMAGE_VERSION) .

push:
	@if docker buildx imagetools inspect $(IMAGE):$(IMAGE_VERSION) >/dev/null 2>&1; then echo "refusing to overwrite existing image tag: $(IMAGE):$(IMAGE_VERSION)" >&2; exit 1; fi
	docker buildx build --platform $(PLATFORMS) --build-arg DSH_VERSION=$(DSH_VERSION) --build-arg IMAGE_VERSION=$(IMAGE_VERSION) --build-arg IMAGE_REVISION=$$(git describe --always --dirty) --build-arg NODE_IMAGE=$(NODE_IMAGE) --build-arg PNPM_VERSION=$(PNPM_VERSION) --build-arg DSH_ALWAYS_ON_VERSION=$(DSH_ALWAYS_ON_VERSION) --build-arg DSH_ALWAYS_ON_SHA256=$(DSH_ALWAYS_ON_SHA256) --tag $(IMAGE):$(IMAGE_VERSION) --push .

pull:
	docker pull $(IMAGE):$(IMAGE_VERSION)

ghcr-pull:
	docker pull $(GHCR_IMAGE):$(IMAGE_VERSION)

bwrap-build:
	docker build --pull --file Dockerfile.bwrap --build-arg BASE_IMAGE=$(IMAGE):$(IMAGE_VERSION) --build-arg BWRAP_IMAGE_VERSION=$(BWRAP_IMAGE_VERSION) --tag $(IMAGE):$(BWRAP_IMAGE_VERSION) .

bwrap-push:
	@if docker buildx imagetools inspect $(IMAGE):$(BWRAP_IMAGE_VERSION) >/dev/null 2>&1; then echo "refusing to overwrite existing image tag: $(IMAGE):$(BWRAP_IMAGE_VERSION)" >&2; exit 1; fi
	docker buildx build --platform $(PLATFORMS) --file Dockerfile.bwrap --build-arg BASE_IMAGE=$(IMAGE):$(IMAGE_VERSION) --build-arg BWRAP_IMAGE_VERSION=$(BWRAP_IMAGE_VERSION) --tag $(IMAGE):$(BWRAP_IMAGE_VERSION) --push .

bwrap-pull:
	docker pull $(IMAGE):$(BWRAP_IMAGE_VERSION)

ungoogled-build:
	docker build --pull --build-arg DSH_VERSION=$(DSH_VERSION) --build-arg IMAGE_VERSION=$(UNGOOGLED_IMAGE_VERSION) --build-arg IMAGE_REVISION=$$(git describe --always --dirty) --build-arg NODE_IMAGE=$(NODE_IMAGE) --build-arg PNPM_VERSION=$(PNPM_VERSION) --build-arg DSH_ALWAYS_ON_VERSION=$(DSH_ALWAYS_ON_VERSION) --build-arg DSH_ALWAYS_ON_SHA256=$(DSH_ALWAYS_ON_SHA256) --build-arg CHROMIUM_FLAVOR=ungoogled --build-arg UNGOOGLED_CHROMIUM_VERSION=$(UNGOOGLED_CHROMIUM_VERSION) --build-arg UNGOOGLED_CHROMIUM_AMD64_SHA256=$(UNGOOGLED_CHROMIUM_AMD64_SHA256) --build-arg UNGOOGLED_CHROMIUM_ARM64_SHA256=$(UNGOOGLED_CHROMIUM_ARM64_SHA256) --tag $(IMAGE):$(UNGOOGLED_IMAGE_VERSION) .

ungoogled-multiarch-build:
	docker buildx build --platform $(PLATFORMS) --build-arg DSH_VERSION=$(DSH_VERSION) --build-arg IMAGE_VERSION=$(UNGOOGLED_IMAGE_VERSION) --build-arg IMAGE_REVISION=$$(git describe --always --dirty) --build-arg NODE_IMAGE=$(NODE_IMAGE) --build-arg PNPM_VERSION=$(PNPM_VERSION) --build-arg DSH_ALWAYS_ON_VERSION=$(DSH_ALWAYS_ON_VERSION) --build-arg DSH_ALWAYS_ON_SHA256=$(DSH_ALWAYS_ON_SHA256) --build-arg CHROMIUM_FLAVOR=ungoogled --build-arg UNGOOGLED_CHROMIUM_VERSION=$(UNGOOGLED_CHROMIUM_VERSION) --build-arg UNGOOGLED_CHROMIUM_AMD64_SHA256=$(UNGOOGLED_CHROMIUM_AMD64_SHA256) --build-arg UNGOOGLED_CHROMIUM_ARM64_SHA256=$(UNGOOGLED_CHROMIUM_ARM64_SHA256) --tag $(IMAGE):$(UNGOOGLED_IMAGE_VERSION) .

ungoogled-push:
	@if docker buildx imagetools inspect $(IMAGE):$(UNGOOGLED_IMAGE_VERSION) >/dev/null 2>&1; then echo "refusing to overwrite existing image tag: $(IMAGE):$(UNGOOGLED_IMAGE_VERSION)" >&2; exit 1; fi
	docker buildx build --platform $(PLATFORMS) --build-arg DSH_VERSION=$(DSH_VERSION) --build-arg IMAGE_VERSION=$(UNGOOGLED_IMAGE_VERSION) --build-arg IMAGE_REVISION=$$(git describe --always --dirty) --build-arg NODE_IMAGE=$(NODE_IMAGE) --build-arg PNPM_VERSION=$(PNPM_VERSION) --build-arg DSH_ALWAYS_ON_VERSION=$(DSH_ALWAYS_ON_VERSION) --build-arg DSH_ALWAYS_ON_SHA256=$(DSH_ALWAYS_ON_SHA256) --build-arg CHROMIUM_FLAVOR=ungoogled --build-arg UNGOOGLED_CHROMIUM_VERSION=$(UNGOOGLED_CHROMIUM_VERSION) --build-arg UNGOOGLED_CHROMIUM_AMD64_SHA256=$(UNGOOGLED_CHROMIUM_AMD64_SHA256) --build-arg UNGOOGLED_CHROMIUM_ARM64_SHA256=$(UNGOOGLED_CHROMIUM_ARM64_SHA256) --tag $(IMAGE):$(UNGOOGLED_IMAGE_VERSION) --push .

ungoogled-pull:
	docker pull $(IMAGE):$(UNGOOGLED_IMAGE_VERSION)

market-build:
	docker build --pull --file Dockerfile.market --build-arg BASE_IMAGE=$(IMAGE):$(IMAGE_VERSION) --build-arg NODE_IMAGE=$(NODE_IMAGE) --build-arg DSH_MARKET_VERSION=$(DSH_MARKET_VERSION) --build-arg MARKET_IMAGE_VERSION=$(MARKET_IMAGE_VERSION) --tag $(IMAGE):$(MARKET_IMAGE_VERSION) .

market-push:
	@if docker buildx imagetools inspect $(IMAGE):$(MARKET_IMAGE_VERSION) >/dev/null 2>&1; then echo "refusing to overwrite existing image tag: $(IMAGE):$(MARKET_IMAGE_VERSION)" >&2; exit 1; fi
	docker buildx build --platform $(PLATFORMS) --file Dockerfile.market --build-arg BASE_IMAGE=$(IMAGE):$(IMAGE_VERSION) --build-arg NODE_IMAGE=$(NODE_IMAGE) --build-arg DSH_MARKET_VERSION=$(DSH_MARKET_VERSION) --build-arg MARKET_IMAGE_VERSION=$(MARKET_IMAGE_VERSION) --tag $(IMAGE):$(MARKET_IMAGE_VERSION) --push .

market-pull:
	docker pull $(IMAGE):$(MARKET_IMAGE_VERSION)

.PHONY: superagent-build superagent-smoke superagent-pull superagent-up superagent-down
superagent-build:
	docker build --file Dockerfile.superagent --build-arg BASE_IMAGE=$(IMAGE):$(MARKET_IMAGE_VERSION) --build-arg SUPERAGENT_IMAGE_VERSION=$(SUPERAGENT_IMAGE_VERSION) --build-arg SUPERAGENT_REVISION=$(SUPERAGENT_REVISION) --build-arg IMAGE_REVISION=$$(git describe --always --dirty) --tag $(IMAGE):$(SUPERAGENT_IMAGE_VERSION) .

superagent-smoke:
	node scripts/superagent-smoke.cjs $(IMAGE):$(SUPERAGENT_IMAGE_VERSION)

superagent-pull:
	docker compose -p dsh-superagent -f compose.yaml -f compose.superagent.yaml pull

superagent-up:
	docker compose -p dsh-superagent -f compose.yaml -f compose.superagent.yaml up -d --no-build

superagent-down:
	docker compose -p dsh-superagent -f compose.yaml -f compose.superagent.yaml down

up:
	docker compose up --detach --no-build

down:
	docker compose down

logs:
	docker compose logs --follow deepseek-harness

lan-up:
	docker compose --env-file $(LAN_ENV_FILE) -f compose.yaml -f compose.lan.yaml pull
	docker compose --env-file $(LAN_ENV_FILE) -f compose.yaml -f compose.lan.yaml up --detach --no-build

lan-down:
	docker compose --env-file $(LAN_ENV_FILE) -f compose.yaml -f compose.lan.yaml down

lan-logs:
	docker compose --env-file $(LAN_ENV_FILE) -f compose.yaml -f compose.lan.yaml logs --follow deepseek-harness lan-gateway

compose-check:
	docker compose -p dsh-superagent -f compose.yaml -f compose.superagent.yaml config --quiet
	docker compose config --quiet
	docker compose -f compose.yaml -f compose.market.yaml config --quiet
	docker compose -f compose.yaml -f compose.bwrap.yaml config --quiet
	docker compose -f compose.yaml -f compose.podman.yaml config --quiet
	DSH_LAN_BIND_ADDRESS=127.0.0.1 DSH_LAN_HOST=dsh-lan.test DSH_LAN_USERNAME=smoke DSH_LAN_PASSWORD_HASH=not-used CADDY_IMAGE=$(CADDY_IMAGE) docker compose -f compose.yaml -f compose.lan.yaml config --quiet
	DSH_LAN_BIND_ADDRESS=127.0.0.1 DSH_LAN_HOST=dsh-lan.test DSH_LAN_USERNAME=smoke DSH_LAN_PASSWORD_HASH=not-used CADDY_IMAGE=$(CADDY_IMAGE) docker compose -f compose.yaml -f compose.market.yaml -f compose.lan.yaml config --quiet

helm-check:
	helm lint --strict charts/deepseek-harness
	helm template deepseek-harness charts/deepseek-harness >/dev/null
	helm template deepseek-harness charts/deepseek-harness --set persistence.enabled=false --set credentials.existingSecret=dsh-provider-credentials --set workspace.existingClaim=dsh-workspace >/dev/null

plugin-check:
	node --test plugins/dsh-alertmanager/incident.test.js
	@for file in plugins/dsh-alertmanager/*.js; do node --check "$$file"; done
	node --check plugins/dsh-alertmanager/integration/install-panel.cjs
	node --check scripts/superagent-init.cjs
	node --check scripts/superagent-smoke.cjs
	sh -n scripts/deepseek-harness-superagent-entrypoint
	node --check scripts/dsh-web-relay.cjs
	node --test scripts/dsh-web-relay.test.cjs
	node --check plugins/dsh-browser-desktop/index.js
	node --check plugins/dsh-browser-desktop/client.js
	node --test plugins/dsh-browser-desktop/client.test.js
	node --check scripts/dsh-market-repair-store
	sh -n scripts/chromium-docker
	sh -n scripts/deepseek-harness-entrypoint
	sh -n scripts/dsh-container
	sh -n scripts/gh-container
	sh -n scripts/glab-container
	sh -n scripts/deepseek-harness-market-entrypoint
	bash -n scripts/check-upstream-dsh.sh
	bash -n scripts/check-version-consistency.sh
	bash -n scripts/always-on-smoke.sh
	bash -n scripts/bwrap-smoke.sh
	bash -n scripts/bwrap-bash-env
	bash -n scripts/lan-smoke.sh
	bash -n scripts/podman-smoke.sh
	bash -n scripts/smoke.sh
	npm --cache "$${TMPDIR:-/tmp}/dsh-browser-plugin-npm-cache" pack --dry-run --json ./plugins/dsh-browser-desktop >/dev/null

dockerhub-check:
	bash -n scripts/render-dockerhub-readme.sh
	bash scripts/render-dockerhub-readme.sh README.md /dev/null

version-check:
	./scripts/check-version-consistency.sh $(DSH_VERSION) $(IMAGE_VERSION) $(PNPM_VERSION) $(DSH_MARKET_VERSION) $(MARKET_IMAGE_VERSION) $(BROWSER_PLUGIN_VERSION) $(UNGOOGLED_CHROMIUM_VERSION) $(UNGOOGLED_IMAGE_VERSION) $(UNGOOGLED_CHROMIUM_AMD64_SHA256) $(UNGOOGLED_CHROMIUM_ARM64_SHA256) $(BWRAP_IMAGE_VERSION) $(CADDY_VERSION) $(DSH_ALWAYS_ON_VERSION) $(DSH_ALWAYS_ON_SHA256) $(GH_VERSION) $(GH_AMD64_SHA256) $(GH_ARM64_SHA256) $(GLAB_VERSION) $(GLAB_AMD64_SHA256) $(GLAB_ARM64_SHA256)

.PHONY: ui-check

ui-check:
	node --check scripts/capture-readme.cjs

verify: compose-check helm-check plugin-check dockerhub-check version-check ui-check

upstream-check:
	./scripts/check-upstream-dsh.sh $(DSH_VERSION)

smoke:
	./scripts/smoke.sh $(IMAGE):$(IMAGE_VERSION) $(DSH_VERSION) $(PNPM_VERSION)

lan-smoke:
	CADDY_IMAGE=$(CADDY_IMAGE) ./scripts/lan-smoke.sh $(IMAGE) $(IMAGE_VERSION)

podman-up:
	$(PODMAN_COMPOSE) -f compose.yaml -f compose.podman.yaml pull
	$(PODMAN_COMPOSE) -f compose.yaml -f compose.podman.yaml up --detach --no-build

podman-down:
	$(PODMAN_COMPOSE) -f compose.yaml -f compose.podman.yaml down

podman-logs:
	$(PODMAN_COMPOSE) -f compose.yaml -f compose.podman.yaml logs --follow deepseek-harness

podman-smoke:
	./scripts/podman-smoke.sh $(IMAGE):$(IMAGE_VERSION) $(DSH_VERSION)

bwrap-smoke:
	./scripts/bwrap-smoke.sh $(IMAGE):$(BWRAP_IMAGE_VERSION)

ungoogled-smoke:
	./scripts/smoke.sh $(IMAGE):$(UNGOOGLED_IMAGE_VERSION) $(DSH_VERSION) $(PNPM_VERSION) "" ungoogled $(UNGOOGLED_CHROMIUM_VERSION)

market-smoke:
	./scripts/smoke.sh $(IMAGE):$(MARKET_IMAGE_VERSION) $(DSH_VERSION) $(PNPM_VERSION) $(DSH_MARKET_VERSION)

inspect:
	docker buildx imagetools inspect $(IMAGE):$(IMAGE_VERSION)

ghcr-inspect:
	docker buildx imagetools inspect $(GHCR_IMAGE):$(IMAGE_VERSION)

market-inspect:
	docker buildx imagetools inspect $(IMAGE):$(MARKET_IMAGE_VERSION)

ungoogled-inspect:
	docker buildx imagetools inspect $(IMAGE):$(UNGOOGLED_IMAGE_VERSION)

bwrap-inspect:
	docker buildx imagetools inspect $(IMAGE):$(BWRAP_IMAGE_VERSION)
