#!/usr/bin/env bash
set -Eeuo pipefail

dsh_version="${1:?missing DSH version}"
image_version="${2:?missing image version}"
pnpm_version="${3:?missing pnpm version}"
market_version="${4:?missing market version}"
market_image_version="${5:?missing market image version}"
browser_plugin_version="${6:?missing browser plugin version}"
ungoogled_chromium_version="${7:?missing ungoogled-chromium version}"
ungoogled_image_version="${8:?missing ungoogled image version}"
ungoogled_amd64_sha256="${9:?missing ungoogled-chromium amd64 sha256}"
ungoogled_arm64_sha256="${10:?missing ungoogled-chromium arm64 sha256}"
bwrap_image_version="${11:?missing bubblewrap image version}"
caddy_version="${12:?missing Caddy version}"
always_on_version="${13:?missing dsh-always-on version}"
always_on_sha256="${14:?missing dsh-always-on tarball sha256}"
gh_version="${15:?missing gh version}"
gh_amd64_sha256="${16:?missing gh amd64 sha256}"
gh_arm64_sha256="${17:?missing gh arm64 sha256}"
glab_version="${18:?missing glab version}"
glab_amd64_sha256="${19:?missing glab amd64 sha256}"
glab_arm64_sha256="${20:?missing glab arm64 sha256}"

require_literal() {
  local file="$1"
  local literal="$2"
  if ! grep -F --quiet -- "${literal}" "${file}"; then
    printf 'version consistency check failed: %s does not contain %s\n' "${file}" "${literal}" >&2
    return 1
  fi
}

require_literal Dockerfile "ARG DSH_VERSION=${dsh_version}"
require_literal Dockerfile "ARG IMAGE_VERSION=${image_version}"
require_literal Dockerfile "ARG PNPM_VERSION=${pnpm_version}"
require_literal Dockerfile '"@deepseek-ai/dsh-browser-use@${DSH_VERSION}"'
require_literal Dockerfile '"@deepseek-ai/dsh-experimental-browser-use-playwright-mcp@${DSH_VERSION}"'
require_literal Dockerfile 'COPY scripts/dsh-container /usr/local/bin/dsh'
require_literal Dockerfile 'COPY scripts/dsh-web-relay.cjs /opt/deepseek-harness/dsh-web-relay.cjs'
require_literal web.cordis.patch.yml "host: '127.0.0.1'"
require_literal web.market.cordis.patch.yml "host: '127.0.0.1'"
require_literal Dockerfile "ARG NODE_IMAGE=docker.io/library/node:24.22.3-trixie"
require_literal Dockerfile "ARG UNGOOGLED_CHROMIUM_VERSION=${ungoogled_chromium_version}"
require_literal Dockerfile "ARG UNGOOGLED_CHROMIUM_AMD64_SHA256=${ungoogled_amd64_sha256}"
require_literal Dockerfile "ARG UNGOOGLED_CHROMIUM_ARM64_SHA256=${ungoogled_arm64_sha256}"
require_literal Dockerfile.market "ARG NODE_IMAGE=docker.io/library/node:24.22.3-trixie"
require_literal Dockerfile.market "ARG BASE_IMAGE=docker.io/runzhliu/deepseek-harness:${image_version}"
require_literal Dockerfile.market "ARG DSH_MARKET_VERSION=${market_version}"
require_literal Dockerfile.market "ARG MARKET_IMAGE_VERSION=${market_image_version}"
require_literal Dockerfile.superagent "ARG BASE_IMAGE=docker.io/runzhliu/deepseek-harness:${market_image_version}"
require_literal Dockerfile.superagent "ARG SUPERAGENT_IMAGE_VERSION=${image_version}-superagent.1"
require_literal compose.superagent.yaml "SUPERAGENT_IMAGE_VERSION:-${image_version}-superagent.1"
require_literal .github/workflows/publish-superagent.yml "SUPERAGENT_IMAGE_VERSION: ${image_version}-superagent.1"
require_literal .github/workflows/ci.yml './scripts/smoke.sh deepseek-harness:ci-superagent-'
require_literal README.md "${image_version}-superagent.1"
require_literal README.en.md "${image_version}-superagent.1"
require_literal Dockerfile.bwrap "ARG BASE_IMAGE=docker.io/runzhliu/deepseek-harness:${image_version}"
require_literal Dockerfile.bwrap "ARG BWRAP_IMAGE_VERSION=${bwrap_image_version}"
require_literal Dockerfile.bwrap 'apt-get install --yes --no-install-recommends bubblewrap'
require_literal compose.yaml "DSH_IMAGE_VERSION:-${image_version}"
require_literal compose.yaml 'DSH_IMAGE_REPOSITORY:-docker.io/runzhliu/deepseek-harness'
require_literal compose.yaml 'NODE_IMAGE:-docker.io/library/node:24.22.3-trixie'
require_literal compose.yaml 'DSH_BROWSER_USE_ENABLED: ${DSH_BROWSER_USE_ENABLED:-1}'
require_literal compose.market.yaml "MARKET_IMAGE_VERSION:-${market_image_version}"
require_literal compose.bwrap.yaml "BWRAP_IMAGE_VERSION:-${bwrap_image_version}"
require_literal compose.bwrap.yaml 'seccomp=unconfined'
require_literal compose.bwrap.yaml 'systempaths=unconfined'
require_literal compose.lan.yaml "docker.io/library/caddy:${caddy_version}-alpine"
require_literal compose.podman.yaml 'userns_mode: "keep-id:uid=1000,gid=1000"'
require_literal compose.podman.yaml 'in_pod: false'
require_literal compose.podman.yaml '${DSH_WORKSPACE:-dsh-workspace}:/workspace:Z'
require_literal .env.example "DSH_VERSION=${dsh_version}"
require_literal .env.example "DSH_IMAGE_VERSION=${image_version}"
require_literal .env.example "PNPM_VERSION=${pnpm_version}"
require_literal .env.example 'DSH_IMAGE_REPOSITORY=docker.io/runzhliu/deepseek-harness'
require_literal .env.example 'NODE_IMAGE=docker.io/library/node:24.22.3-trixie'
require_literal .env.lan.example "CADDY_IMAGE=docker.io/library/caddy:${caddy_version}-alpine"
require_literal .env.lan.example "DSH_IMAGE_VERSION=${image_version}"
require_literal charts/deepseek-harness/Chart.yaml "appVersion: \"${dsh_version}\""
require_literal charts/deepseek-harness/Chart.yaml "image: docker.io/runzhliu/deepseek-harness:${image_version}"
require_literal charts/deepseek-harness/values.yaml 'repository: docker.io/runzhliu/deepseek-harness'
require_literal charts/deepseek-harness/values.yaml "tag: ${image_version}"
require_literal scripts/smoke.sh "runzhliu/deepseek-harness:${image_version}"
require_literal scripts/dsh-container 'NARB_DISABLE_NATIVE_CACHE=1'
require_literal scripts/deepseek-harness-entrypoint '/usr/local/bin/dsh "$@" &'
require_literal scripts/deepseek-harness-entrypoint 'dsh-experimental-browser-use-playwright-mcp'
require_literal scripts/podman-smoke.sh "docker.io/runzhliu/deepseek-harness:${image_version}"
require_literal scripts/podman-smoke.sh 'command -v podman-compose'
require_literal scripts/podman-smoke.sh 'podman-compose 1.6.0 or newer is required'
require_literal scripts/bwrap-smoke.sh "docker.io/runzhliu/deepseek-harness:${bwrap_image_version}"
require_literal scripts/bwrap-smoke.sh '--security-opt seccomp=unconfined'
require_literal scripts/bwrap-smoke.sh '--security-opt systempaths=unconfined'
require_literal .github/workflows/ci.yml "IMAGE_VERSION=${image_version}"
require_literal .github/workflows/ci.yml "MARKET_IMAGE_VERSION=${market_image_version}"
require_literal .github/workflows/ci.yml "IMAGE_VERSION=${ungoogled_image_version}"
require_literal .github/workflows/ci.yml "UNGOOGLED_CHROMIUM_VERSION=${ungoogled_chromium_version}"
require_literal .github/workflows/ci.yml "UNGOOGLED_CHROMIUM_AMD64_SHA256=${ungoogled_amd64_sha256}"
require_literal .github/workflows/ci.yml "UNGOOGLED_CHROMIUM_ARM64_SHA256=${ungoogled_arm64_sha256}"
require_literal .github/workflows/ci.yml "${dsh_version} ${pnpm_version} ${market_version}"
require_literal .github/workflows/ci.yml './scripts/podman-smoke.sh localhost/deepseek-harness:ci-amd64'
require_literal .github/workflows/ci.yml 'podman-compose/bin/podman-compose'
require_literal .github/workflows/ci.yml 'podman-compose==1.6.0'
require_literal .github/workflows/ci.yml "BWRAP_IMAGE_VERSION=${bwrap_image_version}"
require_literal .github/workflows/ci.yml './scripts/bwrap-smoke.sh deepseek-harness:ci-bwrap'
require_literal .github/workflows/ci.yml 'bwrap: Failed to make / slave: Permission denied'
require_literal .github/workflows/publish-ghcr.yml "default: ${image_version}"
require_literal .github/workflows/publish-dockerhub.yml "DSH_VERSION: ${dsh_version}"
require_literal .github/workflows/publish-dockerhub.yml "IMAGE_VERSION: ${image_version}"
require_literal .github/workflows/publish-dockerhub.yml "MARKET_IMAGE_VERSION: ${market_image_version}"
require_literal .github/workflows/publish-dockerhub.yml "UNGOOGLED_IMAGE_VERSION: ${ungoogled_image_version}"
require_literal .github/workflows/publish-dockerhub.yml "BWRAP_IMAGE_VERSION: ${bwrap_image_version}"
require_literal .github/workflows/upstream-dsh.yml "./scripts/check-upstream-dsh.sh ${dsh_version}"
require_literal .github/workflows/capture-readme.yml "default: ${dsh_version}"
require_literal .github/workflows/capture-readme.yml "DSH_UI_MARKET_VERSION: ${market_version}"
require_literal plugins/dsh-browser-desktop/package.json "\"version\": \"${browser_plugin_version}\""
require_literal plugins/dsh-browser-desktop/package.json '"@deepseek-ai/dsh-client-modules"'
require_literal web.cordis.patch.yml "name: '@deepseek-ai/dsh-browser-use'"
require_literal web.cordis.patch.yml "name: '@deepseek-ai/dsh-experimental-browser-use-playwright-mcp'"
require_literal web.cordis.patch.yml "endpoint: 'http://127.0.0.1:9222'"
require_literal Dockerfile "ARG DSH_ALWAYS_ON_VERSION=${always_on_version}"
require_literal Dockerfile "ARG DSH_ALWAYS_ON_SHA256=${always_on_sha256}"
require_literal Dockerfile "ARG GH_VERSION=${gh_version}"
require_literal Dockerfile "ARG GH_AMD64_SHA256=${gh_amd64_sha256}"
require_literal Dockerfile "ARG GH_ARM64_SHA256=${gh_arm64_sha256}"
require_literal Dockerfile "ARG GLAB_VERSION=${glab_version}"
require_literal Dockerfile "ARG GLAB_AMD64_SHA256=${glab_amd64_sha256}"
require_literal Dockerfile "ARG GLAB_ARM64_SHA256=${glab_arm64_sha256}"
require_literal Dockerfile 'GH_CONFIG_DIR=/home/node/.dsh/gh'
require_literal Dockerfile 'GLAB_CONFIG_DIR=/home/node/.dsh/glab-cli'
require_literal scripts/smoke.sh "GH_VERSION:-${gh_version}"
require_literal scripts/smoke.sh "GLAB_VERSION:-${glab_version}"
require_literal scripts/superagent-smoke.cjs "contract.gh.includes('${gh_version}')"
require_literal Dockerfile 'ENV DSH_ALWAYS_ON=0'
always_on_patch='"--patch", "/opt/deepseek-harness/plugins/dsh-always-on/cordis.patch.yml"'
require_literal Dockerfile "${always_on_patch}"
require_literal Dockerfile.market "${always_on_patch}"
require_literal Dockerfile.superagent "${always_on_patch}"
require_literal charts/deepseek-harness/values.yaml '/opt/deepseek-harness/plugins/dsh-always-on/cordis.patch.yml'
require_literal compose.lan.yaml '/opt/deepseek-harness/plugins/dsh-always-on/cordis.patch.yml'
require_literal compose.yaml 'DSH_ALWAYS_ON: ${DSH_ALWAYS_ON:-0}'
require_literal .env.example 'DSH_ALWAYS_ON=0'
require_literal scripts/deepseek-harness-entrypoint '@dsh-software-factory/dsh-always-on'
require_literal scripts/always-on-smoke.sh "DSH_ALWAYS_ON_VERSION:-${always_on_version}"
require_literal README.md "@dsh-software-factory/dsh-always-on@${always_on_version}"
require_literal README.en.md "@dsh-software-factory/dsh-always-on@${always_on_version}"
require_literal README.md "runzhliu/deepseek-harness:${image_version}"
require_literal README.md "--build-arg DSH_VERSION=${dsh_version}"
require_literal README.md "DSH_VERSION=${dsh_version} DSH_IMAGE_VERSION=${image_version}"
require_literal README.md "runzhliu/deepseek-harness:${market_image_version}"
require_literal README.md "runzhliu/deepseek-harness:${ungoogled_image_version}"
require_literal README.md "runzhliu/deepseek-harness:${bwrap_image_version}"
require_literal README.md "ungoogled-chromium@${ungoogled_chromium_version}"
require_literal README.md "runzhliu-dsh-browser-desktop-${browser_plugin_version}.tgz"
require_literal README.md "caddy:${caddy_version}-alpine"
require_literal README.en.md "runzhliu/deepseek-harness:${image_version}"
require_literal README.en.md "--build-arg DSH_VERSION=${dsh_version}"
require_literal README.en.md "DSH_VERSION=${dsh_version} DSH_IMAGE_VERSION=${image_version}"
require_literal README.en.md "runzhliu/deepseek-harness:${market_image_version}"
require_literal README.en.md "runzhliu/deepseek-harness:${ungoogled_image_version}"
require_literal README.en.md "runzhliu/deepseek-harness:${bwrap_image_version}"
require_literal README.en.md "ungoogled-chromium@${ungoogled_chromium_version}"
require_literal README.en.md "runzhliu-dsh-browser-desktop-${browser_plugin_version}.tgz"
require_literal README.en.md "caddy:${caddy_version}-alpine"
require_literal SKILL.md "runzhliu/deepseek-harness:${image_version}"
require_literal SKILL.md "${ungoogled_image_version}"
require_literal SKILL.md "${bwrap_image_version}"
require_literal SKILL.md "caddy:${caddy_version}-alpine"
require_literal README.md 'compose.podman.yaml'
require_literal README.en.md 'compose.podman.yaml'
require_literal SKILL.md 'compose.podman.yaml'
require_literal README.md 'compose.bwrap.yaml'
require_literal README.en.md 'compose.bwrap.yaml'
require_literal SKILL.md 'compose.bwrap.yaml'

printf 'versions are consistent: image=%s dsh=%s pnpm=%s market=%s browser-plugin=%s ungoogled-chromium=%s bwrap=%s caddy=%s dsh-always-on=%s gh=%s glab=%s\n' \
  "${image_version}" "${dsh_version}" "${pnpm_version}" "${market_version}" "${browser_plugin_version}" "${ungoogled_chromium_version}" "${bwrap_image_version}" "${caddy_version}" "${always_on_version}" "${gh_version}" "${glab_version}"
