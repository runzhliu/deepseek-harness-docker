#!/usr/bin/env bash
set -Eeuo pipefail

image="${1:-runzhliu/deepseek-harness:0.4.1-alpha.1-r2}"
expected_version="${2:-0.4.1-alpha.1}"
expected_pnpm_version="${3:-10.15.1}"
expected_market_version="${4:-}"
expected_chromium_flavor="${5:-debian}"
expected_ungoogled_version="${6:-}"
suffix="${RANDOM}-$$"
container="deepseek-harness-smoke-${suffix}"
volume="deepseek-harness-smoke-home-${suffix}"

cleanup() {
  docker container rm --force "${container}" >/dev/null 2>&1 || true
  docker volume rm "${volume}" >/dev/null 2>&1 || true
}
trap cleanup EXIT INT TERM

actual_version="$(docker run --rm "${image}" --version)"
if [[ "${actual_version}" != "${expected_version}" ]]; then
  echo "expected dsh ${expected_version}, got ${actual_version}" >&2
  exit 1
fi

actual_pnpm_version="$(docker run --rm --entrypoint pnpm "${image}" --version)"
if [[ "${actual_pnpm_version}" != "${expected_pnpm_version}" ]]; then
  echo "expected pnpm ${expected_pnpm_version}, got ${actual_pnpm_version}" >&2
  exit 1
fi

browser_use_versions="$(docker run --rm --entrypoint node "${image}" -e '
  const root = "/usr/local/lib/node_modules/@deepseek-ai/dsh/node_modules/@deepseek-ai"
  const core = require(`${root}/dsh-browser-use/package.json`).version
  const provider = require(`${root}/dsh-experimental-browser-use-playwright-mcp/package.json`).version
  process.stdout.write(`${core}\n${provider}`)
')"
if [[ "${browser_use_versions}" != "${expected_version}"$'\n'"${expected_version}" ]]; then
  echo "official Browser Use packages do not match DSH ${expected_version}: ${browser_use_versions}" >&2
  exit 1
fi

actual_node_version="$(docker run --rm --entrypoint node "${image}" --version)"
if [[ "${actual_node_version}" != v24.22.3 ]]; then
  echo "expected pinned Node.js 24.22.3, got ${actual_node_version}" >&2
  exit 1
fi

actual_chromium_flavor="$(docker image inspect --format '{{ index .Config.Labels "io.github.runzhliu.deepseek-harness.chromium.flavor" }}' "${image}")"
if [[ "${actual_chromium_flavor}" != "${expected_chromium_flavor}" ]]; then
  echo "expected Chromium flavor ${expected_chromium_flavor}, got ${actual_chromium_flavor:-missing label}" >&2
  exit 1
fi
if [[ "${expected_chromium_flavor}" == ungoogled ]]; then
  if [[ -z "${expected_ungoogled_version}" ]]; then
    echo "the ungoogled smoke test requires an expected Chromium version" >&2
    exit 1
  fi
  actual_ungoogled_version="$(docker image inspect --format '{{ index .Config.Labels "io.github.runzhliu.deepseek-harness.chromium.ungoogled.version" }}' "${image}")"
  if [[ "${actual_ungoogled_version}" != "${expected_ungoogled_version}" ]]; then
    echo "expected ungoogled-chromium ${expected_ungoogled_version}, got ${actual_ungoogled_version:-missing label}" >&2
    exit 1
  fi
fi

inherited_node_env="$(docker run --rm --entrypoint node "${image}" -e \
  'process.stdout.write(process.env.NODE_ENV ?? "")')"
if [[ -n "${inherited_node_env}" ]]; then
  echo "the image must not inject NODE_ENV into user commands: ${inherited_node_env}" >&2
  exit 1
fi

runtime_contract="$(docker run --rm --entrypoint sh "${image}" -ec '
  . /etc/os-release
  if [ "${VERSION_CODENAME:-}" != trixie ]; then
    echo "expected Debian trixie, got ${VERSION_CODENAME:-unknown}" >&2
    exit 1
  fi
  libc_version="$(getconf GNU_LIBC_VERSION)"
  if [ "${libc_version}" != "glibc 2.41" ]; then
    echo "expected glibc 2.41, got ${libc_version}" >&2
    exit 1
  fi
  for command_name in bash cc curl file gh git glab jq less make python3 rg rsync ssh tar unzip wget xz zip; do
    if ! command -v "${command_name}" >/dev/null 2>&1; then
      echo "required coding-agent command is missing: ${command_name}" >&2
      exit 1
    fi
  done
  gh --version | grep -F "gh version ${GH_VERSION:-2.106.1}" >/dev/null
  glab --version | grep -F "glab ${GLAB_VERSION:-1.135.0}" >/dev/null
  case "${GH_CONFIG_DIR:-}" in
    /home/node/.dsh/*) ;;
    *) echo "GH_CONFIG_DIR must persist under /home/node/.dsh: ${GH_CONFIG_DIR:-unset}" >&2; exit 1 ;;
  esac
  case "${GLAB_CONFIG_DIR:-}" in
    /home/node/.dsh/*) ;;
    *) echo "GLAB_CONFIG_DIR must persist under /home/node/.dsh: ${GLAB_CONFIG_DIR:-unset}" >&2; exit 1 ;;
  esac
  printf "debian=%s libc=%s tools=ok\n" "${VERSION_CODENAME}" "${libc_version}"
')"
echo "runtime contract passed for ${image} (${runtime_contract})"

docker run --rm \
  --read-only \
  --tmpfs /tmp:rw,noexec,nosuid,nodev,size=64m \
  --tmpfs /dsh:rw,nosuid,nodev,size=64m,uid=1000,gid=1000 \
  --env DSH_HOME=/dsh \
  --entrypoint sh \
  "${image}" -c '
    set -eu
    expected_gh="/dsh/${GH_CONFIG_DIR##*/}"
    gh config set prompt disabled
    test -f "${expected_gh}/config.yml"
    glab config set -g check_update false
    test -f /dsh/glab-cli/config.yml

    GH_CONFIG_DIR=/dsh/custom-gh gh config set prompt disabled
    test -f /dsh/custom-gh/config.yml
    GLAB_CONFIG_DIR=/dsh/custom-glab glab config set -g check_update false
    test -f /dsh/custom-glab/config.yml

    cat <<'\''EOF'\'' >/dsh/check-env.cjs
const assert = require("node:assert/strict")
const fs = require("node:fs")
if (!String(process.argv[1] || "").includes("@deepseek-ai/dsh")) return
assert.equal(process.env.GH_CONFIG_DIR, process.env.EXPECTED_GH_CONFIG_DIR)
assert.equal(process.env.GLAB_CONFIG_DIR, process.env.EXPECTED_GLAB_CONFIG_DIR)
assert.equal(process.env.NPM_CONFIG_CACHE, process.env.EXPECTED_NPM_CONFIG_CACHE)
if (process.env.EXPECTED_PNPM_STORE) {
  assert.equal(process.env.npm_config_store_dir, process.env.EXPECTED_PNPM_STORE)
}
fs.writeFileSync("/dsh/env-checked", "ok\n")
EOF

    run_entrypoint() {
      rm -f /dsh/env-checked
      if [ -x /usr/local/bin/deepseek-harness-superagent-entrypoint ]; then
        /usr/local/bin/deepseek-harness-superagent-entrypoint --version >/dev/null
      elif [ -x /usr/local/bin/deepseek-harness-market-entrypoint ]; then
        /usr/local/bin/deepseek-harness-market-entrypoint --version >/dev/null
      else
        /usr/local/bin/deepseek-harness-entrypoint --version >/dev/null
      fi
      test -f /dsh/env-checked
    }

    expected_pnpm_store=""
    if [ -n "${npm_config_store_dir:-}" ]; then
      expected_pnpm_store="/dsh/pnpm-store"
    fi

    NODE_OPTIONS="--require /dsh/check-env.cjs" \
      EXPECTED_GH_CONFIG_DIR="${expected_gh}" \
      EXPECTED_GLAB_CONFIG_DIR=/dsh/glab-cli \
      EXPECTED_NPM_CONFIG_CACHE=/dsh/npm-cache \
      EXPECTED_PNPM_STORE="${expected_pnpm_store}" \
      run_entrypoint

    NODE_OPTIONS="--require /dsh/check-env.cjs" \
      GH_CONFIG_DIR=/dsh/custom-gh \
      GLAB_CONFIG_DIR=/dsh/custom-glab \
      NPM_CONFIG_CACHE=/dsh/custom-npm \
      npm_config_store_dir="${expected_pnpm_store:+/dsh/custom-pnpm}" \
      EXPECTED_GH_CONFIG_DIR=/dsh/custom-gh \
      EXPECTED_GLAB_CONFIG_DIR=/dsh/custom-glab \
      EXPECTED_NPM_CONFIG_CACHE=/dsh/custom-npm \
      EXPECTED_PNPM_STORE="${expected_pnpm_store:+/dsh/custom-pnpm}" \
      run_entrypoint
  '
echo "relocated DSH_HOME contract passed for ${image}"

if [[ -n "${expected_market_version}" ]]; then
  actual_market_version="$(docker run --rm --entrypoint node "${image}" -p \
    'require("/usr/local/lib/node_modules/@deepseek-ai/dsh/node_modules/dshmarket/package.json").version')"
  if [[ "${actual_market_version}" != "${expected_market_version}" ]]; then
    echo "expected dshmarket ${expected_market_version}, got ${actual_market_version}" >&2
    exit 1
  fi
elif ! docker run --rm --entrypoint sh "${image}" -c \
  'test ! -e /usr/local/lib/node_modules/@deepseek-ai/dsh/node_modules/dshmarket'; then
  echo "the default DSH image unexpectedly contains the optional community market" >&2
  exit 1
fi

if [[ -n "${expected_market_version}" ]]; then
  config="$(docker run --rm "${image}" --profile web --patch /opt/deepseek-harness/web.cordis.patch.yml --dump-config)"
else
  config="$(docker run --rm "${image}" web --patch /opt/deepseek-harness/web.cordis.patch.yml --dump-config)"
fi
if [[ "${config}" != *"host: 127.0.0.1"* && "${config}" != *"host: '127.0.0.1'"* ]]; then
  echo "container Web patch must retain the upstream loopback listener" >&2
  exit 1
fi
if [[ "${config}" != *"name: '@deepseek-ai/dsh-browser-use'"* ]] \
    || [[ "${config}" != *"name: '@deepseek-ai/dsh-experimental-browser-use-playwright-mcp'"* ]] \
    || [[ "${config}" != *"mode: attach"* ]] \
    || [[ "${config}" != *"endpoint: http://127.0.0.1:9222"* ]]; then
  echo "container Web patch did not attach official Playwright Browser Use to Chromium" >&2
  exit 1
fi
if [[ -n "${expected_market_version}" ]]; then
  if [[ "${config}" != *"name: dshmarket"* ]]; then
    echo "optional market image did not load dshmarket" >&2
    exit 1
  fi
elif [[ "${config}" == *"name: dshmarket"* ]]; then
  echo "the default DSH Web patch unexpectedly loads the community market" >&2
  exit 1
fi

docker run --rm --entrypoint node "${image}" -e '
  const pty = require("/usr/local/lib/node_modules/@deepseek-ai/dsh/node_modules/node-pty")
  let output = ""
  const child = pty.spawn("/bin/sh", ["-lc", "printf PTY_OK"], {
    name: "xterm", cols: 80, rows: 24, cwd: "/workspace", env: process.env,
  })
  child.onData(data => { output += data })
  child.onExit(event => {
    if (event.exitCode !== 0 || output !== "PTY_OK") process.exit(1)
  })
'

chromium_version="$(docker run --rm --entrypoint chromium-docker "${image}" --version)"
if [[ "${chromium_version}" != Chromium* ]]; then
  echo "expected Chromium in the runtime image, got ${chromium_version}" >&2
  exit 1
fi
if [[ "${expected_chromium_flavor}" == ungoogled ]] \
    && [[ "${chromium_version}" != "Chromium ${expected_ungoogled_version%-*} custom" ]]; then
  echo "expected ungoogled Chromium ${expected_ungoogled_version%-*} custom, got ${chromium_version}" >&2
  exit 1
fi

x_www_browser_path="$(docker run --rm --entrypoint sh "${image}" -ec 'command -v x-www-browser')"
if [[ "${x_www_browser_path}" != /usr/local/bin/x-www-browser ]]; then
  echo "expected x-www-browser to resolve to /usr/local/bin/x-www-browser, got ${x_www_browser_path:-missing}" >&2
  exit 1
fi
x_www_browser_version="$(docker run --rm --entrypoint x-www-browser "${image}" --version)"
if [[ "${x_www_browser_version}" != "${chromium_version}" ]]; then
  echo "expected x-www-browser --version to match chromium-docker, got ${x_www_browser_version}" >&2
  exit 1
fi

browser_dom="$(docker run --rm \
  --entrypoint chromium-docker \
  --read-only \
  --tmpfs /tmp:rw,noexec,nosuid,nodev,size=512m \
  --tmpfs /workspace:rw,nosuid,nodev,size=512m,uid=1000,gid=1000 \
  --shm-size 1g \
  --cap-drop ALL \
  --security-opt no-new-privileges:true \
  "${image}" \
  --headless=new \
  --dump-dom \
  'data:text/html,<main>DSH_BROWSER_OK</main>' \
  2>/dev/null)"
if [[ "${browser_dom}" != *"DSH_BROWSER_OK"* ]]; then
  echo "Chromium did not render a page under the hardened runtime settings" >&2
  exit 1
fi

browser_dom_64m="$(docker run --rm \
  --entrypoint chromium-docker \
  --read-only \
  --tmpfs /tmp:rw,noexec,nosuid,nodev,size=512m \
  --tmpfs /workspace:rw,nosuid,nodev,size=512m,uid=1000,gid=1000 \
  --shm-size 64m \
  --cap-drop ALL \
  --security-opt no-new-privileges:true \
  "${image}" \
  --headless=new \
  --dump-dom \
  'data:text/html,<main>DSH_BROWSER_64M_OK</main>' \
  2>/dev/null)"
if [[ "${browser_dom_64m}" != *"DSH_BROWSER_64M_OK"* ]]; then
  echo "Chromium did not render a page under Docker's default 64m /dev/shm" >&2
  exit 1
fi

docker volume create "${volume}" >/dev/null
is_superagent_variant=0
if [[ "$(docker image inspect --format '{{ index .Config.Labels "io.github.runzhliu.deepseek-harness.variant" }}' "${image}")" == superagent-prototype ]]; then
  is_superagent_variant=1
  # Initialize the dedicated variant before exercising market patch repair;
  # its bootstrap deliberately refuses a partial, unmarked personal profile.
  docker run --rm --volume "${volume}:/home/node/.dsh" "${image}" --profile web --dump-config >/dev/null
fi
if [[ -n "${expected_market_version}" ]]; then
  docker run --rm \
    --user root \
    --volume "${volume}:/home/node/.dsh" \
    --entrypoint sh \
    "${image}" -c '
      mkdir -p /home/node/.dsh/profiles/web
      printf "[]\n" >/home/node/.dsh/profiles/web/cordis.patch.yml
      chown 123456:0 /home/node/.dsh/profiles/web/cordis.patch.yml
      chmod 0644 /home/node/.dsh/profiles/web/cordis.patch.yml
      chown -R 1000:1000 /home/node/.dsh
      chown 123456:0 /home/node/.dsh/profiles/web/cordis.patch.yml
    '
fi
docker run --detach \
  --name "${container}" \
  --publish 127.0.0.1::3080 \
  --read-only \
  --tmpfs /tmp:rw,noexec,nosuid,nodev,size=512m \
  --tmpfs /workspace:rw,nosuid,nodev,size=512m,uid=1000,gid=1000 \
  --shm-size 1g \
  --cap-drop ALL \
  --security-opt no-new-privileges:true \
  --pids-limit 512 \
  --volume "${volume}:/home/node/.dsh" \
  "${image}" >/dev/null

port="$(docker port "${container}" 3080/tcp | awk -F: 'NR == 1 { print $NF }')"
cookie_jar="$(mktemp "${TMPDIR:-/tmp}/deepseek-harness-smoke-cookie.XXXXXX")"

cleanup_web_auth() {
  rm -f "${cookie_jar}"
}
trap 'cleanup_web_auth; cleanup' EXIT INT TERM

web_request() {
  local path="$1"
  shift
  curl --fail --silent --cookie "${cookie_jar}" "http://127.0.0.1:${port}${path}" "$@"
}

market_is_ready() {
  [[ -z "${expected_market_version}" ]] || web_request /dsh-market/status >/dev/null
}

for attempt in $(seq 1 30); do
  unauthenticated_status="$(curl --silent --output /dev/null --write-out '%{http_code}' \
    "http://127.0.0.1:${port}/" || true)"
  launch_token="$(docker logs "${container}" 2>&1 \
    | sed -n 's#^dsh web: http://127\.0\.0\.1:[0-9][0-9]*/?token=\([^ ]*\).*#\1#p' \
    | tail -n 1)"
  if [[ "${unauthenticated_status}" == "401" ]] \
      && [[ -n "${launch_token}" ]] \
      && curl --fail --silent --location \
        --cookie-jar "${cookie_jar}" \
        --cookie "${cookie_jar}" \
        "http://127.0.0.1:${port}/?token=${launch_token}" >/dev/null \
      && docker exec "${container}" node -e \
        "Promise.all([fetch('http://127.0.0.1:6080/vnc.html'), fetch('http://127.0.0.1:9222/json/version')]).then(rs => { if (rs.some(r => !r.ok)) process.exit(1) }).catch(() => process.exit(1))" \
      && web_request /browser-desktop/state >/dev/null \
      && market_is_ready; then
    startup_logs="$(docker logs "${container}" 2>&1)"
    if [[ "${is_superagent_variant}" -eq 0 ]]; then
      if grep -qE 'entries? did not activate|FiberError:' <<<"${startup_logs}"; then
        echo "Harness reported inactive plugin entries on startup:" >&2
        grep -E 'entries? did not activate|FiberError:|pending \(waiting for service:' <<<"${startup_logs}" >&2
        exit 1
      fi
    elif grep -qE 'FiberError:|\(@deepseek-ai/' <<<"${startup_logs}"; then
      # Market repair test wipes cordis.patch.yml to [], which intentionally omits
      # dsh-superagent's required stateDir (verified separately by superagent-smoke.cjs).
      echo "Harness reported core plugin activation failures on startup:" >&2
      grep -E 'entries? did not activate|FiberError:|\(@deepseek-ai/' <<<"${startup_logs}" >&2
      exit 1
    fi
    if ! curl --fail --silent --cookie "${cookie_jar}" "http://127.0.0.1:${port}/" \
      | grep --quiet '"id":"@runzhliu/dsh-browser-desktop"'; then
      echo "Harness boot manifest did not include the browser desktop client plugin" >&2
      exit 1
    fi
    # dsh-always-on ships off: its patch is composed, but DSH_ALWAYS_ON=0
    # leaves the plugin unloaded and DSH's own desktop settings untouched.
    if curl --fail --silent --cookie "${cookie_jar}" "http://127.0.0.1:${port}/" \
      | grep --quiet '"id":"@dsh-software-factory/dsh-always-on"'; then
      echo "dsh-always-on must stay off unless DSH_ALWAYS_ON=1" >&2
      exit 1
    fi
    if [[ "$(curl --silent --output /dev/null --write-out '%{http_code}' --cookie "${cookie_jar}" \
        "http://127.0.0.1:${port}/open-in-app/apps")" != 200 ]]; then
      echo "with dsh-always-on off, the stock open-in-app catalog must stay enabled" >&2
      exit 1
    fi
    if ! docker exec "${container}" node -e '
      const fs = require("node:fs")
      const rows = ["/proc/net/tcp", "/proc/net/tcp6"].flatMap(file => fs.readFileSync(file, "utf8").trim().split("\n").slice(1))
      const listeners = rows.map(row => row.trim().split(/\s+/)).filter(row => row[3] === "0A" && row[1].endsWith(":0C08")).map(row => row[1].split(":")[0])
      if (listeners.some(address => /^0+$/.test(address))) throw new Error("wildcard Web listener")
      if (!listeners.includes("0100007F") || listeners.length !== 2) throw new Error("expected DSH loopback plus exactly one concrete relay listener")
    '; then
      echo "Web listener boundary check failed" >&2
      exit 1
    fi
    if ! web_request /browser-desktop/state | docker exec -i "${container}" node -e '
      Promise.resolve(JSON.parse(require("node:fs").readFileSync(0, "utf8")))
        .then(async state => {
          const desktopPath = new URL(state.desktop.path, "http://127.0.0.1:6080")
          if (state.desktop.port !== 6080 || !/^\/novnc-[^/]+\/vnc\.html$/.test(desktopPath.pathname)) process.exit(1)

          const assetBase = desktopPath.pathname.slice(0, desktopPath.pathname.lastIndexOf("/"))
          const [rfb, browser] = await Promise.all([
            fetch(`http://127.0.0.1:6080${assetBase}/core/rfb.js`).then(response => {
              if (!response.ok) throw new Error(`rfb.js returned HTTP ${response.status}`)
              return response.text()
            }),
            fetch(`http://127.0.0.1:6080${assetBase}/core/util/browser.js`).then(response => {
              if (!response.ok) throw new Error(`browser.js returned HTTP ${response.status}`)
              return response.text()
            })
          ])
          if (!rfb.includes("supportsWebCodecsH264Decode") || !browser.includes("export let supportsWebCodecsH264Decode")) process.exit(1)
        })
        .catch(() => process.exit(1))
    '; then
      echo "browser desktop did not expose a consistent versioned noVNC module tree" >&2
      exit 1
    fi
    if [[ -n "${expected_market_version}" ]]; then
      if ! curl --fail --silent --cookie "${cookie_jar}" "http://127.0.0.1:${port}/" \
        | grep --quiet 'dshmarket'; then
        echo "Harness boot manifest did not include the plugin market client" >&2
        exit 1
      fi
      if ! web_request /dsh-market/status | docker exec -i "${container}" node -e "
        Promise.resolve(JSON.parse(require('node:fs').readFileSync(0, 'utf8')))
          .then(status => {
            if (status.version !== '${expected_market_version}' || status.restart !== false) process.exit(1)
          })
          .catch(() => process.exit(1))
      "; then
        echo "plugin market status did not report the pinned version with self-restart disabled" >&2
        exit 1
      fi
      market_store="$(docker exec "${container}" pnpm store path)"
      if [[ "${market_store}" != /home/node/.dsh/pnpm-store/v* ]]; then
        echo "optional market image did not use its persistent pnpm store: ${market_store}" >&2
        exit 1
      fi
      if ! docker exec "${container}" dsh-market-repair-store --check >/dev/null; then
        echo "fresh optional market profile unexpectedly needs a pnpm store migration" >&2
        exit 1
      fi
      if ! docker exec "${container}" sh -c 'test -w "$DSH_HOME/profiles/web/cordis.patch.yml"'; then
        echo "optional market entrypoint did not repair a read-only profile patch" >&2
        exit 1
      fi
      docker exec \
        --env DSH_HOME=/tmp/dsh-market-repair-test \
        --env npm_config_store_dir=/tmp/dsh-market-repair-store \
        "${container}" node -e '
          const fs = require("node:fs")
          const root = process.env.DSH_HOME
          const modules = `${root}/profiles/web/node_modules`
          fs.rmSync(root, { recursive: true, force: true })
          fs.mkdirSync(modules, { recursive: true })
          fs.mkdirSync(`${root}/local-package`)
          fs.writeFileSync(`${root}/local-package/package.json`, "{\"name\":\"local-package\",\"version\":\"1.0.0\"}\n")
          fs.writeFileSync(`${root}/profiles/web/package.json`, "{\"name\":\"market-repair-smoke\",\"private\":true,\"dependencies\":{\"local-package\":\"file:../../local-package\"}}\n")
          fs.writeFileSync(`${modules}/.modules.yaml`, "storeDir: /tmp/old-pnpm-store/v11\n")
          fs.mkdirSync(`${root}/unmanaged-plugin`)
          fs.symlinkSync(`${root}/unmanaged-plugin`, `${modules}/unmanaged-plugin`)
        '
      docker exec \
        --env DSH_HOME=/tmp/dsh-market-repair-test \
        --env npm_config_store_dir=/tmp/dsh-market-repair-store \
        "${container}" dsh-market-repair-store >/dev/null
      if ! docker exec \
        --env DSH_HOME=/tmp/dsh-market-repair-test \
        "${container}" node -e '
          const fs = require("node:fs")
          const root = process.env.DSH_HOME
          const metadata = fs.readFileSync(`${root}/profiles/web/node_modules/.modules.yaml`, "utf8")
          const backups = fs.readdirSync(`${root}/backups`)
          if (!metadata.includes("/tmp/dsh-market-repair-store/v10")) process.exit(1)
          if (fs.readlinkSync(`${root}/profiles/web/node_modules/unmanaged-plugin`) !== `${root}/unmanaged-plugin`) process.exit(1)
          if (!fs.existsSync(`${root}/profiles/web/node_modules/local-package/package.json`)) process.exit(1)
          if (backups.length !== 1 || !fs.existsSync(`${root}/backups/${backups[0]}/node_modules/.modules.yaml`)) process.exit(1)
        '; then
        echo "optional market pnpm store migration did not preserve its backup and external plugin link" >&2
        exit 1
      fi
    fi
    if ! web_request /browser-desktop/open --header 'Content-Type: application/json' \
        --data '{"url":"http://127.0.0.1:3080"}' | docker exec -i "${container}" node -e '
      Promise.resolve(JSON.parse(require("node:fs").readFileSync(0, "utf8")))
        .then(result => {
          if (result.status !== "opened" || result.url !== "http://127.0.0.1:3080/") process.exit(1)
        })
        .catch(() => process.exit(1))
    '; then
      echo "browser_open transport did not open a Chromium tab" >&2
      exit 1
    fi
    if [[ "${expected_chromium_flavor}" == ungoogled ]]; then
      sleep 5
      if docker exec "${container}" sh -c \
        'grep -i ":146C " /proc/net/tcp /proc/net/tcp6 >/dev/null 2>&1'; then
        echo "ungoogled-chromium unexpectedly established a TCP connection to GCM port 5228" >&2
        exit 1
      fi
      if docker exec "${container}" sh -c \
        'grep -i "google_apis/gcm" /tmp/dsh-desktop/chromium.log >/dev/null 2>&1'; then
        echo "ungoogled-chromium unexpectedly emitted Google Cloud Messaging logs" >&2
        exit 1
      fi
    fi
    if docker logs "${container}" 2>&1 | grep --quiet 'opening the default browser'; then
      echo "dsh web attempted to open a host browser; the container command must include --no-open" >&2
      exit 1
    fi
    if [[ -n "${expected_market_version}" ]]; then
      features="Harness, official Browser Use, optional plugin market, and noVNC desktop"
    elif [[ "${expected_chromium_flavor}" == ungoogled ]]; then
      features="official Harness Browser Use, noVNC desktop, and no GCM port 5228 activity"
    else
      features="official Harness Browser Use and noVNC desktop"
    fi
    echo "smoke test passed for ${image} (${features}) on 127.0.0.1:${port}"
    "$(dirname "$0")/always-on-smoke.sh" "${image}"
    exit 0
  fi
  if ! docker container inspect "${container}" >/dev/null 2>&1; then
    echo "container exited before the Web endpoint became ready" >&2
    exit 1
  fi
  sleep 1
done

docker logs "${container}" >&2
echo "Web endpoint did not become ready within 30 seconds" >&2
exit 1
