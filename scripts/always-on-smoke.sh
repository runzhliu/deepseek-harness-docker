#!/usr/bin/env bash
# Smoke test for the optional dsh-always-on file bridge, run by scripts/smoke.sh
# after the default boot (where it must be off and DSH stock). Here it boots the
# image with DSH_ALWAYS_ON=1 and DSH_ALWAYS_ON_CDN=0 and checks that:
#   - the pinned package is installed with no runtime dependency of its own;
#   - DSH reports no desktop and the open-in-app catalog is gone;
#   - the editor's cdn setting reaches the browser as false;
#   - its routes refuse unauthenticated (401) and cross-site (403) requests;
#   - a file uploaded through it downloads back byte for byte.
# No model is needed: a Session is only created, never run.
set -Eeuo pipefail

image="${1:?usage: always-on-smoke.sh IMAGE}"
expected_version="${DSH_ALWAYS_ON_VERSION:-0.10.0}"
plugin=/opt/deepseek-harness/plugins/dsh-always-on
# The image's workspace mount; SMOKE_WORKSPACE overrides it only for local dry runs.
workspace="${SMOKE_WORKSPACE:-/workspace}"
suffix="${RANDOM}-$$"
container="deepseek-harness-always-on-smoke-${suffix}"
volume="deepseek-harness-always-on-smoke-home-${suffix}"
cookie_jar="$(mktemp "${TMPDIR:-/tmp}/always-on-smoke-cookie.XXXXXX")"
sent="$(mktemp "${TMPDIR:-/tmp}/always-on-smoke-sent.XXXXXX")"
received="$(mktemp "${TMPDIR:-/tmp}/always-on-smoke-received.XXXXXX")"

cleanup() {
  docker container rm --force "${container}" >/dev/null 2>&1 || true
  docker volume rm "${volume}" >/dev/null 2>&1 || true
  rm -f "${cookie_jar}" "${sent}" "${received}"
}
trap cleanup EXIT INT TERM

fail() {
  echo "dsh-always-on smoke: $*" >&2
  exit 1
}

# The pinned package, unmodified, with nothing beside DSH's schemastery link.
docker run --rm --entrypoint node "${image}" -e '
  const fs = require("node:fs")
  const [plugin, expected] = process.argv.slice(1)
  const manifest = require(`${plugin}/package.json`)
  if (manifest.version !== expected) throw new Error(`version ${manifest.version}, expected ${expected}`)
  if (Object.keys(manifest.dependencies ?? {}).length !== 0) throw new Error("runtime dependencies")
  const scopes = fs.readdirSync(`${plugin}/node_modules`)
  const linked = fs.readdirSync(`${plugin}/node_modules/@deepseek-ai`)
  if (scopes.join() !== "@deepseek-ai" || linked.join() !== "schemastery") throw new Error(`node_modules: ${scopes} ${linked}`)
  if (!fs.lstatSync(`${plugin}/node_modules/@deepseek-ai/schemastery`).isSymbolicLink()) throw new Error("schemastery is not the DSH link")
' "${plugin}" "${expected_version}" || fail "package ${expected_version} is not installed as pinned"

docker volume create "${volume}" >/dev/null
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
  --env DSH_ALWAYS_ON=1 \
  --env DSH_ALWAYS_ON_CDN=0 \
  --env DSH_DESKTOP_ENABLED=0 \
  --volume "${volume}:/home/node/.dsh" \
  "${image}" >/dev/null

port="$(docker port "${container}" 3080/tcp | awk -F: 'NR == 1 { print $NF }')"
base="http://127.0.0.1:${port}"

ready=0
for _ in $(seq 1 30); do
  launch_token="$(docker logs "${container}" 2>&1 \
    | sed -n 's#^dsh web: http://127\.0\.0\.1:[0-9][0-9]*/?token=\([^ ]*\).*#\1#p' \
    | tail -n 1)"
  if [[ -n "${launch_token}" ]] && curl --fail --silent --location \
      --cookie-jar "${cookie_jar}" --cookie "${cookie_jar}" \
      "${base}/?token=${launch_token}" >/dev/null; then
    ready=1
    break
  fi
  docker container inspect "${container}" >/dev/null 2>&1 || fail "container exited before the Web endpoint became ready"
  sleep 1
done
[[ "${ready}" == 1 ]] || { docker logs "${container}" >&2; fail "Web endpoint did not become ready within 30 seconds"; }

status() {
  curl --silent --output /dev/null --write-out '%{http_code}' "$@"
}

# One Remote method call over DSH's authenticated /api channel; prints the result.
remote() {
  local method="$1" arguments="$2"
  curl --fail --silent --cookie "${cookie_jar}" \
    --header 'Content-Type: application/json' --header "Origin: ${base}" \
    --data "{\"type\":\"client-request\",\"rpcId\":\"always-on-smoke\",\"method\":\"${method}\",\"payload\":{\"args\":${arguments}}}" \
    "${base}/api/${method}" | docker exec -i "${container}" node -e '
      const response = JSON.parse(require("node:fs").readFileSync(0, "utf8"))
      if (!response.result?.ok) throw new Error(JSON.stringify(response.result))
      process.stdout.write(JSON.stringify(response.result.value))
    '
}

[[ "$(remote desktopFiles/canOpen '{}')" == false ]] \
  || fail "DSH still reports a desktop to open files on"
[[ "$(status --cookie "${cookie_jar}" "${base}/open-in-app/apps")" == 404 ]] \
  || fail "the open-in-app catalog is still served"

curl --fail --silent --cookie "${cookie_jar}" "${base}/" | docker exec -i "${container}" node -e '
  const html = require("node:fs").readFileSync(0, "utf8")
  const mark = "globalThis[\"__DSH_BOOT__\"] = "
  const start = html.indexOf(mark)
  const boot = JSON.parse(html.slice(start + mark.length, html.indexOf("</script>", start)).trim().replace(/;$/, ""))
  const row = boot.entries.find(entry => entry.id === "@dsh-software-factory/dsh-always-on")
  if (row === undefined) throw new Error("client module missing from the boot graph")
  if (row.config?.cdn !== false) throw new Error(`cdn setting: ${JSON.stringify(row.config)}`)
' || fail "the client module did not load with cdn: false"

for route in download.file download.folder; do
  [[ "$(status "${base}/api/${route}?path=/workspace")" == 401 ]] \
    || fail "unauthenticated GET /api/${route} was not refused with 401"
done
for route in save.file upload.file create.file delete.file; do
  [[ "$(status --request POST --header 'Content-Type: application/json' --data '{}' "${base}/api/${route}")" == 401 ]] \
    || fail "unauthenticated POST /api/${route} was not refused with 401"
  [[ "$(status --request POST --cookie "${cookie_jar}" --header 'Sec-Fetch-Site: cross-site' \
      --header 'Content-Type: application/json' --data '{}' "${base}/api/${route}")" == 403 ]] \
    || fail "cross-site POST /api/${route} was not refused with 403"
done

session="$(remote session/create "{\"request\":{\"cwd\":\"${workspace}\"}}" \
  | docker exec -i "${container}" node -p 'JSON.parse(require("node:fs").readFileSync(0, "utf8")).sessionId')"
[[ "${session}" == session-* ]] || fail "could not create a Session in ${workspace}: ${session}"

head -c 3000000 /dev/urandom >"${sent}"
[[ "$(status --request POST --cookie "${cookie_jar}" --header "Origin: ${base}" \
    --header 'Content-Type: application/octet-stream' --data-binary "@${sent}" \
    "${base}/api/upload.file?sessionId=${session}&directory=${workspace//\//%2F}&name=always-on-smoke.bin")" == 201 ]] \
  || fail "upload into ${workspace} failed"
curl --fail --silent --cookie "${cookie_jar}" --output "${received}" \
    "${base}/api/download.file?path=${workspace//\//%2F}%2Falways-on-smoke.bin" \
  || fail "download from ${workspace} failed"
cmp --silent "${sent}" "${received}" || fail "the downloaded file differs from the uploaded one"

echo "dsh-always-on ${expected_version} smoke passed: no desktop, cdn off in the browser, 401/403 fence, 3 MB upload/download round trip"
