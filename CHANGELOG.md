# Changelog

All notable changes to this project are documented here.

## 0.1.51 - 2027-01-01

- Release container revision `0.4.1-alpha.1-r2` across all five image variants and Helm chart `0.1.51`: update the bundled optional file bridge to `@dsh-software-factory/dsh-always-on` `0.10.1`, supporting the `ctx.fs.writeText` options of DSH `0.4.1-alpha.1` (fixing browser file saving and creation returning `500`) ([#65](https://github.com/runzhliu/deepseek-harness-docker/pull/65)).
- Pin transitive npm resolution for `DSH_VERSION=0.4.1-alpha.1` to `--before=2026-12-31T00:00:00Z` in `Dockerfile` (keeping `@deepseek-ai/cordis@4.3.1-alpha.1` instead of upstream's breaking `4.3.1-alpha.2` publish, which broke `@deepseek-ai/dsh-user-approval` and downstream `permission`/`dsh-superagent` activation), and fail `scripts/smoke.sh` if startup logs report inactive plugin entries or `FiberError`.

## 0.1.50 - 2026-12-30

- Upgrade DSH and both official Browser Use packages to `0.4.1-alpha.1` (npm `alpha` dist-tag) across all five image variants (`0.4.1-alpha.1-r1`) and Helm chart `0.1.50`. Upstream upgrades Auto Review mode, simplifies session modes into Agent Mode with optional Chat/Traditional toggles, improves Markdown typography, code-viewer text previews, subagent model selection, and per-preset Computer Use toggles, upgrades pi-ai/OAR to `1.12.0`, and syncs Cordis (`ctx.use()`, `FiberError`), `FsWriteOptions`, and `agentPresets.select()` API updates (see upstream upgrade guides; closes [#64](https://github.com/runzhliu/deepseek-harness-docker/issues/64)).

## 0.1.49 - 2026-12-27

- Release container revision `0.4.0-rc.1-r2` across all five image variants and Helm chart `0.1.49`: update the bundled optional file bridge to `@dsh-software-factory/dsh-always-on` `0.10.0` (the new npm name of `@louisremi/dsh-always-on`), supporting the `workspaceFiles` API of DSH `0.4.0-alpha.2` and later (fixing browser editor saves returning `500`) and refusing file actions in sessions that run on a remote execution host ([#63](https://github.com/runzhliu/deepseek-harness-docker/pull/63)).

## 0.1.48 - 2026-12-27

- Upgrade DSH and both official Browser Use packages to `0.4.0-rc.1` (npm `next` dist-tag, first `0.4.0` release candidate) across all five image variants (`0.4.0-rc.1-r1`) and Helm chart `0.1.48`. Upstream consolidates `0.4.0` changes since `0.3.0-rc.5` (session full-text search, per-task auxiliary model configuration, multi-folder workspaces, long-conversation UI responsiveness, CUA/MCP/plugin-manager improvements, prompt-cache fix for compaction summaries, and Cordis/Forge/Agent API updates; see upstream upgrade guides).
- Configure `Acquire::Retries "5"` in `/etc/apt/apt.conf.d/80-retries` (in both `Dockerfile` stages, inherited by derived variants) to avoid transient Debian CDN TLS resets during CI and image builds.

## 0.1.47 - 2026-12-26

- Upgrade DSH and both official Browser Use packages to `0.4.0-alpha.2` across all five image variants (`0.4.0-alpha.2-r1`) and Helm chart `0.1.47`. Upstream adds session full-text search, long-conversation UI responsiveness improvements, on-demand CUA skill loading, unified `scoped-repl` PTC runtime, delayed summary-first context compaction, Cordis Fiber task support, and Forge/Agent/Workspace API updates (see upstream upgrade guides; closes [#62](https://github.com/runzhliu/deepseek-harness-docker/issues/62)).

## 0.1.46 - 2026-12-24

- Upgrade DSH and both official Browser Use packages to `0.4.0-alpha.1` across all five image variants (`0.4.0-alpha.1-r1`) and Helm chart `0.1.46`. Upstream adds per-task auxiliary model configuration, multi-folder workspaces, two-column plugin manager navigation, CodeMirror sidebar previews, CUA improvements, and pi-ai `1.11.0`, while removing workflow/Ralph tools and `@deepseek-ai/dsh-agent-tool-presentation` and updating Cordis/Agent/Session plugin APIs (see upstream upgrade guides).

## 0.1.45 - 2026-12-23

- Upgrade DSH and both official Browser Use packages to `0.3.0-rc.5` across all five image variants (`0.3.0-rc.5-r1`) and Helm chart `0.1.45`. Upstream improves `pwsh` tool parameter compatibility when `description` is omitted and refines status display when foreground shell commands time out and move to the background.
- Symlink `/usr/local/bin/x-www-browser` to `chromium-docker` so Openbox's `Web Browser` menu works in both Debian and `ungoogled` variants, and automatically add `--disable-dev-shm-usage` in `chromium-docker` when available `/dev/shm` is below 256 MiB ([#61](https://github.com/runzhliu/deepseek-harness-docker/issues/61)).

## 0.1.44 - 2026-12-17

- Upgrade DSH and both official Browser Use packages to `0.3.0-rc.4` across all five image variants (`0.3.0-rc.4-r1`) and Helm chart `0.1.44`. Upstream improves Bash tool parameter compatibility so commands can run directly when `description` is omitted at execution time.

## 0.1.43 - 2026-12-16

- Upgrade DSH and both official Browser Use packages to `0.3.0-rc.3` (now the npm `latest` dist-tag) across all five image variants (`0.3.0-rc.3-r1`) and Helm chart `0.1.43`. Upstream enables Computer Use (CUA) by default on supported desktop hosts, adds a virtual pointer to CUA screen-cast previews, fixes Chat mode pulling in unexpected tools when plugins are enabled, and includes macOS/Windows CUA fixes.

## 0.1.42 - 2026-12-14

- Upgrade DSH and both official Browser Use packages to `0.3.0-rc.2` across all five image variants (`0.3.0-rc.2-r1`) and Helm chart `0.1.42`. Upstream adds built-in Computer Use configuration on the Plugins page, an official `cua-mcp` profile template, signed npm Computer Use helper binaries, legacy profile compatibility for deprecated `agents` config, and session-panel expansion fixes.

## 0.1.41 - 2026-12-12

- Upgrade DSH and both official Browser Use packages to `0.3.0-rc.1` (the first `0.3.0` release candidate) across all five image variants (`0.3.0-rc.1-r1`) and Helm chart `0.1.41`. Consolidates the `0.3.0` release features (Code Review view, MCP/CLI Connectors, Web remote device management, session status panel, DeepSeek chat import, experimental IM/timeline/side-conversation/auto-resume plugins, and `dsh-upgrade-plugin` skill) and removes `client-ui-rewind`.

## 0.1.40 - 2026-12-12

- Upgrade DSH and both official Browser Use packages to `0.3.0-alpha.1` across all five image variants (`0.3.0-alpha.1-r1`) and Helm chart `0.1.40`. Upstream adds DeepSeek chat import with chat mode, remote device management, sidebar terminal handback, CodeMirror file preview, Codex/Claude Code MCP import, and pi-ai 1.9.0; custom plugins and overlays should review the `ctx.agents`, `SessionData`, and `exec-host` upgrade guides.
- Derive default `GH_CONFIG_DIR` (including Super Agent's `gh-superagent`), `GLAB_CONFIG_DIR`, `NPM_CONFIG_CACHE`, and `npm_config_store_dir` paths from a relocated `DSH_HOME` in both container entrypoints and thin `gh`/`glab` wrappers (so `docker exec` invocations stay consistent with DSH), while preserving explicit user overrides ([#58](https://github.com/runzhliu/deepseek-harness-docker/issues/58)).

## 0.1.39 - 2026-12-09

- Ship container revision `0.2.3-alpha.4-r2` across all five image variants and Helm chart `0.1.39`.
- Update the bundled optional `@louisremi/dsh-always-on` file bridge to `0.9.0`, whose own bundle patch sets `nativeOpen` on the `workspace-files` row for DSH `0.2.3-alpha.4`, and drop the build-time rewrite of its `cordis.patch.yml` ([#57](https://github.com/runzhliu/deepseek-harness-docker/pull/57)).

## 0.1.38 - 2026-12-05

- Upgrade DSH and both official Browser Use packages to `0.2.3-alpha.4` across all five image variants (`0.2.3-alpha.4-r1`) and Helm chart `0.1.38`. Upstream adds the experimental SSH Environment plugin, experimental session auto-resume, Telegram IM adapter, QR bot binding for Feishu/Lark and QQ, and workspace session archiving.
- Adapt the bundled `@louisremi/dsh-always-on@0.8.0` patch (`nativeOpen` moved from `session-controller` to `workspace-files`) and `scripts/always-on-smoke.sh` (`desktopFiles/canOpen`) for DSH `0.2.3-alpha.4`'s `desktopFiles` Remote migration.

## 0.1.37 - 2026-12-04

- Ship container revision `0.2.3-alpha.3-r3` across all five image variants and Helm chart `0.1.37`.
- Bundle checksum-verified GitHub CLI (`gh` `2.106.1`) and GitLab CLI (`glab` `1.135.0`) in the base image for DSH's built-in GitHub PR and GitLab MR review providers, and persist `GH_CONFIG_DIR=/home/node/.dsh/gh` and `GLAB_CONFIG_DIR=/home/node/.dsh/glab-cli` on the DSH home volume ([#54](https://github.com/runzhliu/deepseek-harness-docker/issues/54)).
- Deduplicate `gh` installation in `Dockerfile.superagent` so all variants share the pinned base binaries.

## 0.1.36 - 2026-12-04

- Ship container revision `0.2.3-alpha.3-r2` across all five image variants and Helm chart `0.1.36`.
- Bundle the optional `@louisremi/dsh-always-on` `0.8.0` file bridge in every variant, off by default: `DSH_ALWAYS_ON=1` adds browser download, upload, editing and file management for `/workspace`, and `DSH_ALWAYS_ON_CDN=0` keeps its editor off `cdn.jsdelivr.net`. The package is pinned by version and tarball SHA-256, installed without scripts, and smoke-tested in both states ([#53](https://github.com/runzhliu/deepseek-harness-docker/issues/53), [#55](https://github.com/runzhliu/deepseek-harness-docker/pull/55)).
- Upgrade `@runzhliu/dsh-browser-desktop` to `0.1.9` and resolve `/browser-desktop/state` and same-port noVNC URLs relative to `document.baseURI` for subpath reverse proxies (`--public-url`), along with the Alertmanager panel API path ([#56](https://github.com/runzhliu/deepseek-harness-docker/issues/56)).
- Document DSH `0.2.3`'s global `Sec-Fetch-Site: cross-site` `403` behavior and diagnostic `curl` check in the LAN troubleshooting docs ([#52](https://github.com/runzhliu/deepseek-harness-docker/issues/52)).

## 0.1.35 - 2026-11-29

- Package DSH and Browser Use 0.2.3-alpha.3 across the five image variants. The Web client now uses React 19 and includes a Connectors tab for MCP servers.
- Ship persistent shell temporary files in the Bubblewrap variant ([#49](https://github.com/runzhliu/deepseek-harness-docker/pull/49)).

## 0.1.34 - 2026-11-23

- Upgrade the five image variants and Helm chart to DSH 0.2.3-alpha.2 on Node.js 24.22.3.
- Adapt the browser desktop, Super Agent and Alertmanager integrations to authenticated Web routes.

## 0.1.33 - 2026-11-19

- Update all five container variants and the Helm chart to DSH `0.2.2-rc.5` with matching Browser Use packages.
- DeepSeek models now use server-side search with no per-search charge. Other models default to the DeepSeek Search API.

## 0.1.32 - 2026-11-18

- Package DSH and the official Browser Use packages at `0.2.2-rc.4` across all five image variants. The Helm chart now defaults to the matching container revision.
- The runtime handles unexpected model responses more reliably. Upstream also fixed LiveShare creation in the desktop app.

## 0.1.31 - 2026-11-13

- Upgrade DSH and official Browser Use packages to `0.2.2-rc.3`, with immutable images and Helm chart `0.1.31`.
- Include the experimental DeepSeek conversation import plugin and upstream desktop-update fixes.

## 0.1.30 - 2026-11-12

- Upgrade DSH and matching Browser Use packages to `0.2.2-rc.2`, with immutable images and Helm chart `0.1.30`.
- Document worktree cleanup and custom plugin migration changes introduced upstream.

## 0.1.29 - 2026-11-05

- Upgrade DSH and matching official Browser Use packages to `0.2.2-rc.1`, with immutable container revisions and Helm chart `0.1.29`.
- Retain the optional Super Agent, market, browser and sandbox variants, with the 0.2.2 migration guidance.

## 0.1.28 - 2026-11-03

- Upgrade DSH and matching official Browser Use packages to `0.2.2-alpha.3`, with fresh immutable container revisions.
- Track the Node.js `24.9.0` minimum, Cordis configuration updates, unified context menus, persistent file-preview tree and consolidated change-request/worktree entry.
- Verify Super Agent and the Alertmanager integration against the new runtime while preserving authentication and sandbox boundaries without modifying DSH core.
- Refresh the README with isolated Light screenshots from the new runtime.

- Add an experimental Alertmanager Source with durable incident deduplication, recovery handling, an authenticated IM bridge adapter, observe-only defaults, and optional native Superagent incident panels.

- Add the optional `0.2.2-alpha.2-r1-superagent.1` image, based on the market variant and the checksum-pinned Super Agent research prototype `6337fc8`.
- Include GitHub CLI, tmux and Git LFS; initialize only a dedicated empty volume with processing, Sources and evaluation off, and preserve configured settings on restart.
- Publish a reviewable plugin patch for DSH 0.2.2 prereleases and explicit published loopback ports; add DSH cookie authentication to management APIs and retain same-origin enforcement without changing DSH core.
- Add native amd64/arm64 CI, immutable Docker Hub / GHCR publication, setup/persistence/data-protection smoke tests, bilingual instructions and a clean Light screenshot.

## 0.1.27 - 2026-10-28

- Upgrade the official runtime and matching Browser Use packages to `@deepseek-ai/dsh@0.2.2-alpha.2`, with immutable container revision `0.2.2-alpha.2-r1` and Helm chart `0.1.27`.
- Include upstream plugin updates and rich descriptions, message quotes, conversation Markdown export, additional locales, and mobile, caching and Session-recovery improvements; also include the RC4 ACP diagnostic fix.
- Document the Node.js 24.9 minimum, Session/tool/PTC integration changes, private-address Web Fetch behavior and explicit custom-model capacity requirements.
- Extend browser-desktop `0.1.6` peer compatibility to the 0.2.2 client runtime, and require a successful model-catalog RPC response in screenshot verification.
- Refresh all three README Light screenshots from the published 0.2.2-alpha.2 market image, captured on 2026-10-28 with versioned provenance and draft-recovery verification.
- Retain loopback authentication, optional HTTPS LAN protection, and immutable Chromium/market pins without modifying upstream source.

## 0.1.26 - 2026-10-24

- Upgrade the official runtime and matching Browser Use packages to `@deepseek-ai/dsh@0.2.1-rc.3`, with immutable container revision `0.2.1-rc.3-r1` and Helm chart `0.1.26`.
- Include upstream More menus for plugin navigation, unsent draft recovery after switching sessions, and API-key model catalog updates aligned with account sign-in.
- Add a manually dispatched, temporary-state-only Light screenshot workflow with provider-directory, navigation, market, noVNC and draft-recovery checks; it uploads reviewable image artifacts without configuring a model or pushing README changes.
- Refresh all three README screenshots from the published RC3 market image, captured on 2026-10-26, with reviewed Light-theme views and machine-readable provenance.
- Retain browser-desktop `0.1.5`, optional market `1.66.9`, pinned ungoogled-chromium `152.0.7977.82-1`, and the existing authentication, network and sandbox boundaries without modifying upstream source.

## 0.1.25 - 2026-10-17

- Upgrade the official runtime and Browser Use packages to `@deepseek-ai/dsh@0.2.1-rc.2`, with immutable container revision `0.2.1-rc.2-r1` and Helm chart `0.1.25`.
- Include upstream DeepSeek-V4.1-Flash-1017 support and opt-in DeepSeek Search / Fetch APIs in Web Search settings; do not enable these APIs or change provider credentials automatically.
- Refresh all three README screenshots from a real, isolated RC2 Light-theme demo, and update their capture provenance: the start page, optional community market, and browser desktop showing the official RC2 Release.
- Retain browser-desktop `0.1.5`, optional market `1.66.9`, pinned ungoogled-chromium `152.0.7977.82-1`, and the existing authentication, loopback/LAN, and sandbox boundaries without modifying upstream source.

## 0.1.24 - 2026-10-17

- Upgrade the official runtime and Browser Use packages to `@deepseek-ai/dsh@0.2.1-rc.1`, with immutable container revision `0.2.1-rc.1-r1` and Helm chart `0.1.24`.
- Track the first 0.2.1 release candidate, which consolidates this cycle's changes; the delta from alpha.5 primarily updates Cordis, HMR, loader, and related vendor dependencies.
- Require release maintenance to refresh Light-theme README screenshots from an isolated, tested container and accurately label their runtime version and capture date.
- Refresh all three README screenshots from a real RC1 demo: the start page, the optional community market, and the browser desktop showing the official RC1 Release.
- Retain the browser desktop, optional community market, privacy and bubblewrap variants, and existing authentication and network boundaries without modifying upstream source.

## 0.1.23 - 2026-10-17

- Upgrade the official runtime and Browser Use packages to `@deepseek-ai/dsh@0.2.1-alpha.5`, with immutable container revision `0.2.1-alpha.5-r1` and Helm chart `0.1.23`.
- Include upstream fixes for stale skill lists after plugin toggles, redundant terminal queries and failed-terminal retries, and Page Up layout shifts on Windows and Linux.
- Include improved PTC Mode guidance, aligned model identity prompts across SDK, Web and headless, and the `conversation.input.model.label` Slot for provider-specific model labels.
- Retain browser-desktop `0.1.5`, optional market `1.66.9`, pinned ungoogled-chromium `152.0.7977.82-1`, and the existing loopback/LAN access model without modifying upstream source.

## 0.1.22 - 2026-10-16

- Upgrade the official runtime and Browser Use packages to `@deepseek-ai/dsh@0.2.1-alpha.4`, with immutable container revision `0.2.1-alpha.4-r1` and Helm chart `0.1.22`.
- Include UI-configured reasoning levels for custom API models and plugin discovery through custom index sources.
- Include upstream fixes for command input, Developer Tools activation, command failure status, and Office delivery, plus faster Linux command startup and older-systemd compatibility.
- Document `engines.dsh` taking precedence for third-party plugin compatibility, with the existing rules retained when it is absent.
- Retain browser-desktop `0.1.5`, optional market `1.66.9`, pinned ungoogled-chromium `152.0.7977.82-1`, and the existing loopback/LAN access model.

## 0.1.21 - 2026-10-15

- Upgrade the official runtime and Browser Use packages to `@deepseek-ai/dsh@0.2.1-alpha.3`, with immutable container revision `0.2.1-alpha.3-r1` and Helm chart `0.1.21`.
- Include upstream local-HTTP account sign-in, sent-message key masking, Minimal-mode image reading and compaction, and fixes for session continuation, plugin reloads, remote Web preferences, and terminals.
- Document the Headless credential-source change, Azure provider rename, and destructive custom-profile recreation flag.
- Highlight the project's early unofficial Docker packaging and ongoing maintenance since August 13, 2026, with a link to the initial commit in both READMEs.
- Retain the supervised concrete-address relay, browser-desktop `0.1.5`, optional market `1.66.9`, pinned ungoogled-chromium `152.0.7977.82-1`, and historical screenshot dates.

## 0.1.20 - 2026-10-09

- Adapt to upstream rejecting wildcard listeners at the configuration layer: keep DSH on loopback and relay one concrete container interface without rewriting authentication or modifying upstream source. Add address-selection, byte-preservation, half-close, and actual listener-boundary tests.
- Upgrade the official runtime and Browser Use packages to `@deepseek-ai/dsh@0.2.1-alpha.2`, with immutable container revision `0.2.1-alpha.2-r1` and Helm chart `0.1.20`.
- Include upstream working-directory switching, shared `AGENTS.md` instructions, experimental Git Worktrees and reasoning translation, font settings, and on-demand Official bundles.
- Include upstream fixes for stuck model streams, stale model settings, background-task status, watcher shutdown, and long-line previews; update the bundled pi-ai adapter to `1.0.2` through the official distribution.
- Document removal of the `both` tool mode and per-row `agent-instructions.dshHome`, Python PTC sandbox requirements, and subagent SDK / Agent Team migrations.
- Keep the existing loopback-only ports and authenticated Caddy LAN gateway despite upstream adding native Web HTTPS. Retain browser-desktop `0.1.5`, optional market `1.66.9`, and the dated Light screenshot provenance.

## 0.1.19 - 2026-10-05

- Upgrade the official runtime and Browser Use packages to `@deepseek-ai/dsh@0.2.1-alpha.1`, published as immutable container revision `0.2.1-alpha.1-r1`.
- Refresh the optional community market variant to `dshmarket@1.66.9` and validate it against the 0.2.1 alpha plugin runtime.
- Update `@runzhliu/dsh-browser-desktop` to `0.1.5`, extending its client-module compatibility declaration to DSH `0.2.1-alpha.1`.
- Add upstream experimental Claude Code Mods compatibility, Agent-assisted plugin creation, draft-preserving initial prompts, Markdown frontmatter previews, `--public-url`, and the optional Developer Tools bundle.
- Include upstream fixes for goal/queued-message editing, queued messages after goal restarts, expandable tool output, plugin style/dependency mapping, and large session lists.
- Track Automation tasks returning to the Web bundle and the breaking removal of runtime invariant exports, subpath `package.json` metadata, and the former composer `stats` entry.
- Add an opt-in `bubblewrap` image and Docker Compose overlay for kernels without Landlock, retaining the non-root user, read-only root, dropped capabilities, and `no-new-privileges`; verify that `/workspace` remains writable while other outer writable mounts are denied.
- Use HTTPS for Debian package downloads so builds remain reliable on networks that block or intercept plain HTTP mirrors.
- Advance the Helm chart to `0.1.19` while retaining the visible Chromium/noVNC human-takeover layer alongside official Browser Use.

## 0.1.18 - 2026-09-30

- Update `@runzhliu/dsh-browser-desktop` to `0.1.4`, declaring compatibility with both the DSH `0.1.2` and `0.2.0` client-module runtimes.
- Upgrade the official runtime and Browser Use packages to `@deepseek-ai/dsh@0.2.0-rc.2`, published as immutable container revision `0.2.0-rc.2-r1`.
- Refresh the optional community market variant to `dshmarket@1.66.7` and validate it against the 0.2.0 RC2 plugin runtime.
- Include upstream plugin-management, expired-image retry, tool-scheduling recovery, Linux npm installation, model-search, and graphical login-shell environment improvements.
- Track automation tasks moving to an optional plugin bundle and the pi-ai 0.87.1 model catalog removing some older model IDs.
- Document the experimental asynchronous-question mode and the safer Bash/PowerShell path-verification guidance.
- Advance the Helm chart to `0.1.18` while retaining the visible Chromium/noVNC human-takeover layer alongside official Browser Use.

## 0.1.17 - 2026-09-25

- Upgrade the official runtime and Browser Use packages to `@deepseek-ai/dsh@0.1.7-rc.2`, published as immutable container revision `0.1.7-rc.2-r1`.
- Refresh the optional community market variant to `dshmarket@1.65.1` and validate it against the RC2 plugin runtime.
- Add upstream persistent scheduled tasks, Web/Desktop shortcut management, and hot-enabling tools in active conversations.
- Include upstream fixes for long-conversation send failures, malformed long tool output, and plugin installation or settings-save failures after interrupted installs or crashes.
- Track RC2 defaults for scheduled tasks and time context, the separately installed Inspector plugin, and split account/API-key model entries.
- Advance the Helm chart to `0.1.17` while retaining the visible Chromium/noVNC human-takeover layer alongside official Browser Use.

## 0.1.16 - 2026-09-24

- Upgrade the official runtime and Browser Use packages to `@deepseek-ai/dsh@0.1.7-rc.1`, published as immutable container revision `0.1.7-rc.1-r1`.
- Refresh the optional community market variant to `dshmarket@1.61.0` and validate it against the RC1 plugin runtime.
- Add upstream Web terminals, session archive management, MCP Resources, resumable Headless sessions with JSON events, remote SSH workspaces, and experimental Browser Use, Computer Use, and Auto review.
- Track the removal of the built-in E2B execution backend and the renamed PTC and workflow services in the compatibility guidance.
- Advance the Helm chart to `0.1.16` while retaining the visible Chromium/noVNC human-takeover layer alongside official Browser Use.

## 0.1.15 - 2026-09-22

- Upgrade the official runtime and Browser Use packages to `@deepseek-ai/dsh@0.1.7-alpha.2`, published as immutable container revision `0.1.7-alpha.2-r1`.
- Include upstream fixes for conversation scrolling, history pagination, successive background-task wakeups, Web restart reconnection, Excel previews, model discovery, and plugin Registry selection.
- Document the `spill-policy.maxInlineBytes` to `maxInlineTokens` compatibility migration.
- Advance the Helm chart to `0.1.15` while retaining the visible Chromium/noVNC human-takeover layer alongside official Browser Use.

## 0.1.14 - 2026-09-22

- Upgrade the official runtime and Browser Use packages to `@deepseek-ai/dsh@0.1.7-alpha.1`, published as immutable container revision `0.1.7-alpha.1-r1`.
- Adopt Session Format V4, Profile-owned plugin settings, declarative Agent Preset bundles, and the official DeepSeek Messages-only adapter.
- Include upstream session/archive, long-conversation, compaction, background-job, file-review, spreadsheet-preview, reverse-proxy subpath, and Playwright Browser Use fixes.
- Advance the Helm chart to `0.1.14` and retain the visible Chromium/noVNC human-takeover layer alongside official Browser Use.

## 0.1.13 - 2026-09-21

- Publish container revision `0.1.6-alpha.2-r2` with the official Playwright MCP Browser Use provider attached to the image's persistent Chromium CDP endpoint.
- Reposition `@runzhliu/dsh-browser-desktop@0.1.3` as the visible browser runtime and human-takeover layer; keep `browser_open` as a reveal/handoff bridge while official Browser Use owns page automation.
- Document the distinct official Sidebar Browser, Browser Use, and browser-desktop roles, including single-Session attachment ownership and reconnect behavior.
- Advance the Helm chart to `0.1.13` for the new immutable image revision.

## 0.1.12 - 2026-09-18

- Upgrade the official runtime to `@deepseek-ai/dsh@0.1.6-alpha.2` and publish the immutable container revision as `0.1.6-alpha.2-r1`.
- Add upstream plugin management, file-change review, Office previews, and sidebar views for URLs, Subagent conversations, and submitted plans.
- Adopt runtime plugin dependency resolution and unloading, persistent Plugin Manager installation in Creator mode, updated Client Session APIs, and the accumulated startup, model, Inbox, Messages API, and approval fixes.
- Preserve the hardened `noexec` `/tmp` mount by loading DSH native addons directly from the immutable packaged tree instead of its new runtime cache.
- Add an opt-in trusted-LAN Compose overlay using `caddy:2.11.4-alpine`, HTTPS with a persistent internal CA, Basic Auth, DSH trusted-host enforcement, and same-origin protection for versioned noVNC routes.
- Keep the default 3080/6080 publications loopback-only and add an end-to-end LAN smoke test covering both authentication layers, Secure cookies, Origin rejection, noVNC, and port bindings.
- Add an official rootless Podman Compose overlay using `keep-id`, SELinux-private workspace labeling, loopback-only ports, and non-root UID 1000 without recursive host ownership changes.
- Qualify default Docker Hub image references so Podman's non-interactive short-name enforcement cannot block builds or startup, require `podman-compose 1.6.0` to obtain spec-compliant volume replacement, and add a rootless Podman CI smoke test for bind writes, persisted state, Web/noVNC health, and port boundaries.
- Move the maintained GitHub Actions to their Node 24-compatible major releases.
- Advance the Helm chart to `0.1.12` with a fully qualified Docker Hub repository default and the DSH `0.1.6-alpha.2` application baseline.

## 0.1.11 - 2026-09-15

- Upgrade the official runtime to `@deepseek-ai/dsh@0.1.6-alpha.1` and publish the immutable container revision as `0.1.6-alpha.1-r1`.
- Add the Web sidebar terminal, archived-session recovery, MCP Resources, resumable Headless sessions, and experimental Browser Use, Computer Use, and Auto review.
- Adopt the new DeepSeek Messages default, renamed PTC and workflow services, optional-plugin startup isolation, and the accumulated session, Web, file-preview, and persistent-Bash fixes.
- Advance the Helm chart to `0.1.10` and document the `0.1.6-alpha.1` compatibility changes for custom providers, plugins, and Cordis patches.

## 0.1.10 - 2026-09-11

- Upgrade the official runtime to `@deepseek-ai/dsh@0.1.5-rc.2` and publish the immutable container revision as `0.1.5-rc.2-r1`.
- Adopt the improved like/dislike confirmation flow, including preserved feedback text and an explicit notice when submission fails.
- Include the refined delivered-file card layout, tighter conversation spacing, and refreshed code-file icons.
- Advance the Helm chart to `0.1.9` while retaining the Session Format V3 backup and downgrade warning.

## 0.1.9 - 2026-09-10

- Upgrade the official runtime to `@deepseek-ai/dsh@0.1.5-rc.1` and publish the immutable container revision as `0.1.5-rc.1-r1`.
- Adopt the first `0.1.5` release candidate, including DeepSeek-V41-Flash, arbitrary file uploads, continuable-subagent queue controls, and dynamic system prompts.
- Include proxy-aware outbound requests, long-session responsiveness and memory improvements, and the accumulated Web, model-provider, MCP, and cross-platform fixes.
- Advance the Helm chart to `0.1.8`; retain the Session Format V3 backup and downgrade warning.

## 0.1.8 - 2026-09-10

- Upgrade the official runtime to `@deepseek-ai/dsh@0.1.5-alpha.2` and publish the immutable container revision as `0.1.5-alpha.2-r1`.
- Adopt right-Sidebar previews for Markdown, source code, HTML, PDF, and images, together with explicit conversation file delivery.
- Include upstream fixes for invalid model configurations, custom-provider Base URL validation, repeated MCP pagination cursors, and npm installs that previously required local `fs-ext` compilation.
- Confirm that the embedded browser plugin's `sidebar.footer.action` and `shell.overlay` slots remain available after the upstream Web panel API changes.
- Advance the Helm chart to `0.1.7` while retaining the existing Session Format V3 backup and downgrade warning.

## 0.1.7 - 2026-09-09

- Upgrade the official runtime to `@deepseek-ai/dsh@0.1.5-alpha.1` and publish the immutable container revision as `0.1.5-alpha.1-r1`.
- Adopt dynamic system prompts, the experimental right Sidebar, Web interaction fixes, and the upstream Agent and Inbox plugin API changes.
- Document the one-way Session Format V3 migration and require users to back up persistent Harness state before upgrading.
- Add a guarded manual GitHub Actions release workflow that publishes the default, market, and ungoogled multi-platform images without overwriting immutable tags.

## 0.1.6 - 2026-09-08

- Publish container revision `0.1.3-alpha.2-r2` without changing the packaged DSH runtime.
- Serve each noVNC module tree from a versioned path so browser caches cannot combine an upgraded `rfb.js` with an older `util/browser.js` and fail on the `supportsWebCodecsH264Decode` import.
- Extend smoke coverage to require the versioned desktop URL and matching H.264 capability exports in both noVNC modules.

## 0.1.5 - 2026-09-08

- Upgrade the official runtime to `@deepseek-ai/dsh@0.1.3-alpha.2` and publish the immutable container revision as `0.1.3-alpha.2-r1`.
- Adopt upstream long-session responsiveness and memory improvements, Web reconnect and auto-scroll fixes, new-model support through `pi-ai@0.85.1`, continuable-subagent queue controls, and Session format v2 migration.
- Validate the upgrade against both native release architectures and a history-heavy persisted-session fixture before publishing.
- Track upstream GitHub Releases even before their matching official npm artifacts become installable, without prematurely changing the pinned runtime.
- Add an explicitly optional `0.1.2-rc.1-r1-ungoogled.1` image that pins and verifies native amd64/arm64 ungoogled-chromium artifacts without replacing the Debian Chromium default.
- Give the privacy variant a separate persistent browser profile and test the complete Harness/noVNC integration for the absence of GCM port `5228` connections and `google_apis/gcm` logs.
- Extend immutable GHCR mirroring and local release commands to cover the ungoogled-chromium variant.

## 0.1.4 - 2026-09-03

- Upgrade the official runtime to `@deepseek-ai/dsh@0.1.2-rc.1` and publish the immutable container revision as `0.1.2-rc.1-r1`.
- Adopt the first `0.1.2` release candidate, including the accumulated session UI, usage metrics, subagent messaging, persistent-shell, Web authentication, and runtime performance fixes published upstream.

## 0.1.3 - 2026-09-02

- Upgrade the official runtime to `@deepseek-ai/dsh@0.1.2-alpha.4` and publish the immutable container revision as `0.1.2-alpha.4-r1`.

## 0.1.2 - 2026-09-01

- Upgrade the official runtime to `@deepseek-ai/dsh@0.1.2-alpha.3` and publish the first immutable container revision as `0.1.2-alpha.3-r1`.
- Upgrade the optional community market to `dshmarket@1.38.1`, the first stable release tested compatible with the new DSH client module system.
- Update the embedded browser plugin to `0.1.2` and migrate its Web dependency from the removed client runtime package to the new client module system.
- Adapt Compose, Helm, and smoke-test health checks to DSH's launch-token authentication: anonymous root requests must return `401`, while the token exchange must produce a working signed browser session.
- Refresh an existing automated upgrade issue when upstream advances again, distinguish npm dist-tags in the report, and close the issue after the pinned version catches up.
- Separate the immutable container revision (`0.1.1-rc.2-r2`) from the packaged upstream DSH version (`0.1.1-rc.2`) so runtime changes cannot silently reuse an existing image tag.
- Stop injecting `NODE_ENV=production` into Agent shells and user projects, and cover the boundary in the image smoke test.
- Default Compose workspaces to a named volume instead of mounting this repository, while keeping explicit host-project bind mounts supported.
- Expose the browser desktop through the Helm Service, provide a 1 GiB `/dev/shm`, and align Kubernetes resource requests and readiness checks with the actual desktop runtime.
- Add a cross-file version consistency check and cover the optional market image on both native release architectures in CI.
- Change the default builder and runtime base from `node:24-bookworm-slim` to the official non-slim `node:24-trixie`, raising the runtime from glibc 2.36 to 2.41.
- Keep the buildpack-deps compiler toolchain available to coding-agent and native-plugin workflows, and add an explicit common CLI contract including `jq`, `less`, `ripgrep`, `rsync`, and `zip`.
- Extend the image smoke test to reject a non-Trixie base, an unexpected glibc version, or any missing required Agent command on both release architectures.
- Link the pinned DSH version to its exact upstream GitHub Release and npm artifact in the README and image metadata.
- Add a daily GitHub Release/npm watcher that opens an upgrade issue only after the newest upstream DSH version is installable from npm.
- Mirror the published Docker Hub multi-platform manifests to `ghcr.io/runzhliu/deepseek-harness`, with digest verification and no rebuild or `latest` tag.
- Add an explicitly optional `Dockerfile.market` derived image and Compose overlay that pin the third-party `dshmarket@1.21.0` package.
- Keep the default Docker target, Compose stack, Helm chart, and DSH Web patch free of the community market.
- Test the default official-DSH integration separately from the optional market variant, including hardened runtime checks and disabled market-owned restarts.
- Keep the optional variant's pnpm store in `dsh-home` and provide an explicit, backed-up migration for profiles created by a different pnpm major.
- Repair only a non-writable regular `cordis.patch.yml` with a byte-equivalent, current-user-owned copy so plugin toggles work after reusing volumes created under another UID.

## 0.1.1 - 2026-08-24

- Upgrade the official runtime to `@deepseek-ai/dsh@0.1.1-rc.2`.
- Disable the upstream automatic browser handoff so the container-managed Chromium desktop remains the single browser lifecycle owner.
- Declare browser desktop plugin compatibility with both the original `0.1.0-rc.6` baseline and the new `0.1.1-rc.2` release candidate.
- Keep the Node.js 24 base, pnpm runtime, hardened Compose deployment, and dual-architecture image layout unchanged after native ARM64 validation.

## 0.1.0 - 2026-08-13

- Package the official `@deepseek-ai/dsh@0.1.0-rc.6` npm distribution.
- Add a Node.js 24 multi-stage, non-root Docker image for `linux/amd64` and `linux/arm64`.
- Add a loopback-only, read-only-root Docker Compose deployment with persistent Harness state.
- Add a single-replica StatefulSet Helm chart with PVC retention, Secret injection, hardened Pod security, and deny-ingress NetworkPolicy.
- Set the interactive home to writable `/workspace`, fixing Web directory creation failures under `/home/node`.
- Add bilingual documentation, smoke tests, CI, security policy, and a sanitized screenshot from the published image.
