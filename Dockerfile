# syntax=docker/dockerfile:1.7

ARG NODE_IMAGE=docker.io/library/node:24.22.3-trixie
FROM ${NODE_IMAGE} AS installer

ARG DSH_VERSION=0.4.1-alpha.1
ARG PNPM_VERSION=10.15.1

# node-pty publishes prebuilds for only some Linux architectures. Keep the
# installer requirements explicit so linux/arm64 can fall back to node-gyp,
# even if a maintainer experiments with another NODE_IMAGE. The default
# non-slim runtime separately retains its development toolchain on purpose.
RUN sed -i 's|http://deb.debian.org|https://deb.debian.org|g' /etc/apt/sources.list.d/debian.sources \
    && printf 'Acquire::Retries "5";\n' > /etc/apt/apt.conf.d/80-retries \
    && apt-get update \
    && apt-get install --yes --no-install-recommends \
      build-essential \
      ca-certificates \
      python3 \
    && rm -rf /var/lib/apt/lists/* \
    && before_flag="" \
    && if [ "${DSH_VERSION}" = "0.4.1-alpha.1" ]; then before_flag="--before=2026-12-31T00:00:00Z"; fi \
    && npm install --global --omit=dev --no-audit --no-fund ${before_flag} \
      --allow-scripts=@deepseek-ai/dsh-subprocess-local,koffi,node-pty,@google/genai,protobufjs \
      "@deepseek-ai/dsh@${DSH_VERSION}" \
      "pnpm@${PNPM_VERSION}" \
    && test "$(dsh --version)" = "${DSH_VERSION}" \
    && test "$(pnpm --version)" = "${PNPM_VERSION}" \
    && if [ "${DSH_VERSION}" = "0.4.1-alpha.1" ]; then \
      test "$(node -p 'require("/usr/local/lib/node_modules/@deepseek-ai/dsh/node_modules/@deepseek-ai/cordis/package.json").version')" = "4.3.1-alpha.1"; \
    fi \
    && npm cache clean --force

# Browser Use is intentionally installed outside DSH's package prefix first.
# Installing extra packages directly into the published DSH tree can make npm
# prune packages that are part of DSH's generated distribution. The isolated
# tree is merged only after DSH itself has been copied into the runtime image.
RUN mkdir -p /opt/dsh-browser-use \
    && before_flag="" \
    && if [ "${DSH_VERSION}" = "0.4.1-alpha.1" ]; then before_flag="--before=2026-12-31T00:00:00Z"; fi \
    && npm install \
      --prefix /opt/dsh-browser-use \
      --package-lock=false \
      --omit=dev \
      --no-audit \
      --no-fund \
      --ignore-scripts \
      --legacy-peer-deps \
      ${before_flag} \
      "@deepseek-ai/dsh-browser-use@${DSH_VERSION}" \
      "@deepseek-ai/dsh-experimental-browser-use-playwright-mcp@${DSH_VERSION}" \
    && test "$(node -p 'require("/opt/dsh-browser-use/node_modules/@deepseek-ai/dsh-browser-use/package.json").version')" = "${DSH_VERSION}" \
    && test "$(node -p 'require("/opt/dsh-browser-use/node_modules/@deepseek-ai/dsh-experimental-browser-use-playwright-mcp/package.json").version')" = "${DSH_VERSION}" \
    && npm cache clean --force

# Optional container file bridge (download, upload, edit and manage workspace
# files from the browser). Like Browser Use, it is resolved outside DSH's
# package prefix. The tarball is the pinned npm release, verified by SHA-256;
# its scripts never run, and it must bring no runtime dependency of its own.
# It stays off unless DSH_ALWAYS_ON=1 (see the runtime stage).
ARG DSH_ALWAYS_ON_VERSION=0.10.1
ARG DSH_ALWAYS_ON_SHA256=2614b7cf55f53dbf43a388b552c89ad6e5dde5329076b52754ac506138048242
RUN mkdir -p /opt/dsh-always-on \
    && npm pack --pack-destination /tmp "@dsh-software-factory/dsh-always-on@${DSH_ALWAYS_ON_VERSION}" \
    && printf '%s  %s\n' "${DSH_ALWAYS_ON_SHA256}" "/tmp/dsh-software-factory-dsh-always-on-${DSH_ALWAYS_ON_VERSION}.tgz" \
      | sha256sum --check --strict - \
    && tar --extract --gzip \
      --file "/tmp/dsh-software-factory-dsh-always-on-${DSH_ALWAYS_ON_VERSION}.tgz" \
      --strip-components=1 \
      --directory /opt/dsh-always-on \
    && npm install \
      --prefix /opt/dsh-always-on \
      --package-lock=false \
      --omit=dev \
      --no-audit \
      --no-fund \
      --ignore-scripts \
    && test "$(node -p 'require("/opt/dsh-always-on/package.json").version')" = "${DSH_ALWAYS_ON_VERSION}" \
    && test "$(node -p 'Object.keys(require("/opt/dsh-always-on/package.json").dependencies ?? {}).length')" = 0 \
    && test ! -e /opt/dsh-always-on/node_modules \
    && test -f /opt/dsh-always-on/dist/index.js \
    && test -f /opt/dsh-always-on/cordis.patch.yml \
    && rm -f "/tmp/dsh-software-factory-dsh-always-on-${DSH_ALWAYS_ON_VERSION}.tgz" \
    && npm cache clean --force

FROM ${NODE_IMAGE}

ARG NODE_IMAGE
ARG DSH_VERSION=0.4.1-alpha.1
ARG DSH_ALWAYS_ON_VERSION=0.10.1
ARG PNPM_VERSION=10.15.1
ARG CHROMIUM_FLAVOR=debian
ARG UNGOOGLED_CHROMIUM_VERSION=152.0.7977.82-1
ARG UNGOOGLED_CHROMIUM_AMD64_SHA256=2c6e464e030f87145e42553c5aa539f6e62163ce677d3eace3c51b4fcbd5e347
ARG UNGOOGLED_CHROMIUM_ARM64_SHA256=1909f42dcc3661bc213f2cf3b5232a9d3c850913b36efa7267ed6499f6cbf87d
ARG TARGETARCH

# Use Node's official non-slim Trixie variant intentionally: its buildpack-deps
# base provides the compiler and common development utilities a coding agent or
# native plugin may need at runtime, while glibc 2.41 accepts newer binaries
# than Bookworm's glibc 2.36. Install the remaining user-facing CLI tools
# explicitly so their availability is covered by the smoke test. The default
# flavor installs Chromium from Debian. The separately tagged ungoogled flavor
# uses a checksum-pinned portable build and still runs natively on amd64/arm64.
# Noto CJK keeps Chinese pages and screenshots readable.
RUN set -eux; \
    case "${CHROMIUM_FLAVOR}" in \
      debian|ungoogled) ;; \
      *) echo "unsupported Chromium flavor: ${CHROMIUM_FLAVOR}" >&2; exit 1 ;; \
    esac; \
    sed -i 's|http://deb.debian.org|https://deb.debian.org|g' /etc/apt/sources.list.d/debian.sources; \
    printf 'Acquire::Retries "5";\n' > /etc/apt/apt.conf.d/80-retries; \
    apt-get update; \
    apt-get install --yes --no-install-recommends \
      ca-certificates \
      curl \
      file \
      fonts-liberation \
      fonts-noto-cjk \
      git \
      jq \
      less \
      novnc \
      openbox \
      openssh-client \
      procps \
      python3 \
      ripgrep \
      rsync \
      tini \
      unzip \
      websockify \
      wget \
      x11-utils \
      x11vnc \
      xterm \
      xvfb \
      zip; \
    if [ "${CHROMIUM_FLAVOR}" = debian ]; then \
      apt-get install --yes --no-install-recommends chromium; \
    else \
      case "${TARGETARCH}" in \
        amd64) \
          ungoogled_arch=x86_64; \
          ungoogled_sha256="${UNGOOGLED_CHROMIUM_AMD64_SHA256}"; \
          ;; \
        arm64) \
          ungoogled_arch=arm64; \
          ungoogled_sha256="${UNGOOGLED_CHROMIUM_ARM64_SHA256}"; \
          ;; \
        *) echo "unsupported architecture for ungoogled-chromium: ${TARGETARCH}" >&2; exit 1 ;; \
      esac; \
      ungoogled_archive="ungoogled-chromium-${UNGOOGLED_CHROMIUM_VERSION}-${ungoogled_arch}_linux.tar.xz"; \
      ungoogled_url="https://github.com/ungoogled-software/ungoogled-chromium-portablelinux/releases/download/${UNGOOGLED_CHROMIUM_VERSION}/${ungoogled_archive}"; \
      curl --fail --location --retry 3 --output "/tmp/${ungoogled_archive}" "${ungoogled_url}"; \
      printf '%s  %s\n' "${ungoogled_sha256}" "/tmp/${ungoogled_archive}" | sha256sum --check --strict -; \
      mkdir -p /opt/ungoogled-chromium; \
      tar --extract --xz --file "/tmp/${ungoogled_archive}" \
        --directory /opt/ungoogled-chromium --strip-components=1; \
      ln -s /opt/ungoogled-chromium/chrome-wrapper /usr/bin/chromium; \
      rm -f "/tmp/${ungoogled_archive}"; \
    fi; \
    rm -rf /var/lib/apt/lists/*; \
    mkdir -p /usr/local/lib/node_modules/@deepseek-ai

# The portable archive contains Chromium itself, but intentionally does not
# bundle the Debian shared libraries it links against. Keep these packages in
# a separate layer so changing the dependency set does not invalidate the much
# larger, checksum-verified browser download above.
RUN if [ "${CHROMIUM_FLAVOR}" = ungoogled ]; then \
      apt-get update; \
      apt-get install --yes --no-install-recommends \
        libasound2t64 \
        libatk-bridge2.0-0t64 \
        libatk1.0-0t64 \
        libatspi2.0-0t64 \
        libcairo2 \
        libdav1d7 \
        libdouble-conversion3 \
        libflac14 \
        libglib2.0-0t64 \
        libharfbuzz-subset0 \
        libharfbuzz0b \
        libjpeg62-turbo \
        liblcms2-2 \
        libminizip1t64 \
        libmp3lame0 \
        libmpg123-0t64 \
        libnspr4 \
        libnss3 \
        libogg0 \
        libopenh264-8 \
        libopenjp2-7 \
        libopus0 \
        libpango-1.0-0 \
        libpulse0 \
        libvorbis0a \
        libvorbisenc2 \
        libx11-6 \
        libxcb1 \
        libxext6 \
        libxkbcommon0 \
        libxnvctrl0; \
      rm -rf /var/lib/apt/lists/*; \
      ! ldd /opt/ungoogled-chromium/chrome | grep -F 'not found'; \
    fi

# Bundle the official GitHub and GitLab CLIs for DSH's built-in PR/MR review
# providers. Both are checksum-verified static binaries for amd64 and arm64.
ARG GH_VERSION=2.106.1
ARG GH_AMD64_SHA256=1bbab1a7006c882dcfb729ea48dd592958b0a681b38da26692018f941955266d
ARG GH_ARM64_SHA256=b661012cb007e5bb27ddc95946c1a4280d266f93af0c99cae7623b7480b72024
ARG GLAB_VERSION=1.135.0
ARG GLAB_AMD64_SHA256=45d86ac243d76370c5c9e0bcd7766e4fe3096b842a871acf0736d94c8a9a6536
ARG GLAB_ARM64_SHA256=00420e2354523f5e587e45ee3b396a545d4cca3ab9f1c04b35b2ef5117c271e9
RUN set -eux; \
    case "${TARGETARCH}" in \
      amd64) \
        gh_sha256="${GH_AMD64_SHA256}"; \
        glab_sha256="${GLAB_AMD64_SHA256}"; \
        ;; \
      arm64) \
        gh_sha256="${GH_ARM64_SHA256}"; \
        glab_sha256="${GLAB_ARM64_SHA256}"; \
        ;; \
      *) echo "unsupported architecture for gh/glab: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    curl --fail --location --retry 3 --output /tmp/gh.tar.gz \
      "https://github.com/cli/cli/releases/download/v${GH_VERSION}/gh_${GH_VERSION}_linux_${TARGETARCH}.tar.gz"; \
    printf '%s  %s\n' "${gh_sha256}" /tmp/gh.tar.gz | sha256sum --check --strict -; \
    install -d -m 0755 /usr/local/libexec/deepseek-harness; \
    tar --extract --gzip --file /tmp/gh.tar.gz --directory /tmp "gh_${GH_VERSION}_linux_${TARGETARCH}/bin/gh"; \
    install -m 0755 "/tmp/gh_${GH_VERSION}_linux_${TARGETARCH}/bin/gh" /usr/local/libexec/deepseek-harness/gh; \
    rm -rf /tmp/gh.tar.gz "/tmp/gh_${GH_VERSION}_linux_${TARGETARCH}"; \
    curl --fail --location --retry 3 --output /tmp/glab.tar.gz \
      "https://gitlab.com/gitlab-org/cli/-/releases/v${GLAB_VERSION}/downloads/glab_${GLAB_VERSION}_linux_${TARGETARCH}.tar.gz"; \
    printf '%s  %s\n' "${glab_sha256}" /tmp/glab.tar.gz | sha256sum --check --strict -; \
    mkdir -p /tmp/glab-unpack; \
    tar --extract --gzip --file /tmp/glab.tar.gz --directory /tmp/glab-unpack bin/glab; \
    install -m 0755 /tmp/glab-unpack/bin/glab /usr/local/libexec/deepseek-harness/glab; \
    rm -rf /tmp/glab.tar.gz /tmp/glab-unpack; \
    /usr/local/libexec/deepseek-harness/gh --version | grep -F "gh version ${GH_VERSION}"; \
    /usr/local/libexec/deepseek-harness/glab --version | grep -F "glab ${GLAB_VERSION}"

# Keep the distro-provided root for backward-compatible direct links, while
# giving the embedded client an immutable path. This prevents a browser from
# combining an upgraded rfb.js with an older cached util/browser.js.
ARG NOVNC_ASSET_REVISION=debian-1.6.0-2
RUN novnc_copy="$(mktemp -d)" \
    && cp -a /usr/share/novnc/. "${novnc_copy}/" \
    && mkdir -p "/usr/share/novnc/novnc-${NOVNC_ASSET_REVISION}" \
    && cp -a "${novnc_copy}/." "/usr/share/novnc/novnc-${NOVNC_ASSET_REVISION}/" \
    && rm -rf "${novnc_copy}"

# dsh misdetects Docker Desktop's WSL2 kernel as WSL and spawns
# wslpath/powershell.exe (absent in the container) to open native paths.
# Fake wslpath echoes the target path; fake powershell.exe hands it to wish
# on the VNC display (:99, viewable through noVNC), so "Open configuration
# file" and host.openPath open the editor instead of failing with ENOENT.
RUN cat > /usr/local/bin/wslpath <<'SHIM'
#!/bin/sh
# Fake wslpath: dsh calls `wslpath -w <path>`; echo the path unchanged.
out=""
for arg in "$@"; do
  case "$arg" in
    -w|-u|-m|--*) ;;
    *) out="$arg" ;;
  esac
done
printf '%s\n' "${out:-/}"
exit 0
SHIM
RUN cat > /usr/local/bin/powershell.exe <<'SHIM'
#!/bin/sh
# Fake powershell.exe: dsh runs
#   powershell.exe -NoProfile -Command "Invoke-Item -LiteralPath '<path>'"
# Extract the path and open it with wish on the VNC desktop, then exit 0 so
# dsh reports the open as successful.
command_text=""
for arg in "$@"; do
  case "$arg" in
    -NoProfile|-Command) ;;
    *) command_text="$arg" ;;
  esac
done
path=""
if [ -n "$command_text" ]; then
  path=$(printf '%s' "$command_text" \
    | sed -n "s/.*-LiteralPath[[:space:]]*'\([^']*\)'[[:space:]]*$/\1/p" \
    | sed "s/''/'/g")
fi
if [ -z "$path" ] || [ ! -e "$path" ]; then exit 0; fi
DISPLAY="${DISPLAY:-:99}" /usr/bin/wish /usr/local/bin/dsh-editor.tcl "$path" >/dev/null 2>&1 &
exit 0
SHIM
RUN cat > /usr/local/bin/dsh-editor.tcl <<'SHIM'
#!/usr/bin/wish
# VNC desktop mini editor, opened by the fake powershell.exe above.
# File mode: edit and Save (Ctrl+S). Directory mode: double-click to descend.
set target [lindex $argv 0]
if {$target eq ""} { exit }

if {[file isdirectory $target]} {
  wm title . "Pick: $target"
  wm geometry . 680x520
  listbox .lb -width 90 -height 30 -yscrollcommand {.vs set}
  scrollbar .vs -command {.lb yview}
  pack .lb -side left -fill both -expand true
  pack .vs -side right -fill y
  foreach f [lsort [glob -nocomplain -directory $target *]] {
    .lb insert end [file tail $f]
  }
  bind .lb <Double-Button-1> {
    set sel [lindex [.lb curselection] 0]
    if {$sel ne ""} {
      exec wish [info script] [file join $target [.lb get $sel]] &
    }
  }
  return
}

wm title . "Edit: $target"
wm geometry . 900x640
frame .bar
button .bar.save -text "Save (Ctrl+S)" -command saveFile
button .bar.close -text "Close (Ctrl+W)" -command exit
label .bar.path -text $target -anchor w
pack .bar.save .bar.close -side left -padx 3 -pady 3
pack .bar.path -side left -fill x -expand true -padx 6
pack .bar -side top -fill x

text .txt -wrap word -undo true -yscrollcommand {.vs set} -font {TkFixedFont 11}
scrollbar .vs -command {.txt yview}
pack .txt -side left -fill both -expand true
pack .vs -side right -fill y

if {[catch {set fd [open $target r]; fconfigure $fd -encoding utf-8; set content [read $fd]; close $fd} err]} {
  tk_messageBox -message "Open failed: $err" -type ok -icon warning
  exit
}
.txt insert 1.0 $content
focus .txt

proc saveFile {} {
  global target
  if {[catch {
    set fd [open $target w]
    fconfigure $fd -encoding utf-8
    puts -nonewline $fd [.txt get 1.0 end-1c]
    close $fd
  } err]} {
    tk_messageBox -message "Save failed: $err" -type ok -icon error
    return
  }
  .bar.save configure -text "Saved ✓"
  after 1200 { .bar.save configure -text "Save (Ctrl+S)" }
}
bind .txt <Control-s> saveFile
bind .txt <Control-w> exit
bind . <Control-s> saveFile
bind . <Control-w> exit
SHIM
RUN chmod 0755 /usr/local/bin/wslpath /usr/local/bin/powershell.exe /usr/local/bin/dsh-editor.tcl

COPY --from=installer /usr/local/lib/node_modules/@deepseek-ai/dsh /usr/local/lib/node_modules/@deepseek-ai/dsh
COPY --from=installer /usr/local/lib/node_modules/pnpm /usr/local/lib/node_modules/pnpm
COPY --from=installer /opt/dsh-browser-use/node_modules/. /usr/local/lib/node_modules/@deepseek-ai/dsh/node_modules/
COPY --from=installer /opt/dsh-always-on /opt/deepseek-harness/plugins/dsh-always-on
COPY scripts/chromium-docker /usr/local/bin/chromium-docker
COPY scripts/dsh-container /usr/local/bin/dsh
COPY scripts/gh-container /usr/local/bin/gh
COPY scripts/glab-container /usr/local/bin/glab
COPY scripts/deepseek-harness-entrypoint /usr/local/bin/deepseek-harness-entrypoint
COPY scripts/dsh-web-relay.cjs /opt/deepseek-harness/dsh-web-relay.cjs
COPY plugins/dsh-browser-desktop /opt/deepseek-harness/plugins/dsh-browser-desktop

RUN chmod 0755 /usr/local/bin/chromium-docker \
        /usr/local/bin/dsh \
        /usr/local/bin/gh \
        /usr/local/bin/glab \
        /usr/local/bin/deepseek-harness-entrypoint \
    && mkdir -p \
      /usr/local/lib/node_modules/@deepseek-ai/dsh/node_modules/@runzhliu \
      /opt/deepseek-harness/plugins/dsh-browser-desktop/node_modules/@deepseek-ai \
      /opt/deepseek-harness/plugins/dsh-always-on/node_modules/@deepseek-ai \
    && ln -s /opt/deepseek-harness/plugins/dsh-browser-desktop \
      /usr/local/lib/node_modules/@deepseek-ai/dsh/node_modules/@runzhliu/dsh-browser-desktop \
    && ln -s /usr/local/lib/node_modules/@deepseek-ai/dsh/node_modules/@deepseek-ai/schemastery \
      /opt/deepseek-harness/plugins/dsh-browser-desktop/node_modules/@deepseek-ai/schemastery \
    && ln -s /usr/local/lib/node_modules/@deepseek-ai/dsh/node_modules/@deepseek-ai/schemastery \
      /opt/deepseek-harness/plugins/dsh-always-on/node_modules/@deepseek-ai/schemastery \
    && ln -s ../lib/node_modules/pnpm/bin/pnpm.cjs /usr/local/bin/pnpm \
    && ln -s ../lib/node_modules/pnpm/bin/pnpx.cjs /usr/local/bin/pnpx \
    && ln -s chromium-docker /usr/local/bin/chrome \
    && ln -s chromium-docker /usr/local/bin/google-chrome \
    && ln -s chromium-docker /usr/local/bin/google-chrome-stable \
    && ln -s chromium-docker /usr/local/bin/x-www-browser \
    && if [ ! -e /usr/share/novnc/index.html ]; then \
      ln -s vnc.html /usr/share/novnc/index.html; \
    fi \
    && test "$(dsh --version)" = "${DSH_VERSION}" \
    && gh --version | grep -F "gh version ${GH_VERSION}" \
    && glab --version | grep -F "glab ${GLAB_VERSION}" \
    && test "$(pnpm --version)" = "${PNPM_VERSION}" \
    && test "$(node -p 'require("/usr/local/lib/node_modules/@deepseek-ai/dsh/node_modules/@deepseek-ai/dsh-browser-use/package.json").version')" = "${DSH_VERSION}" \
    && test "$(node -p 'require("/usr/local/lib/node_modules/@deepseek-ai/dsh/node_modules/@deepseek-ai/dsh-experimental-browser-use-playwright-mcp/package.json").version')" = "${DSH_VERSION}" \
    && node -e "Promise.all([import('/usr/local/lib/node_modules/@deepseek-ai/dsh/node_modules/@deepseek-ai/dsh-browser-use/lib/index.js'), import('/usr/local/lib/node_modules/@deepseek-ai/dsh/node_modules/@deepseek-ai/dsh-experimental-browser-use-playwright-mcp/lib/index.js')])" \
    && test "$(node -p 'require("/opt/deepseek-harness/plugins/dsh-always-on/package.json").version')" = "${DSH_ALWAYS_ON_VERSION}" \
    && node -e "import('/opt/deepseek-harness/plugins/dsh-always-on/dist/index.js').then(m => { if (typeof m.apply !== 'function' || typeof m.Config !== 'function') process.exit(1) })" \
    && chromium-docker --version

ENV DSH_HOME=/home/node/.dsh \
    DSH_TELEMETRY_DISABLED=1 \
    DSH_NOVNC_ASSET_REVISION=${NOVNC_ASSET_REVISION} \
    CHROMIUM_FLAVOR=${CHROMIUM_FLAVOR} \
    HOME=/workspace \
    NPM_CONFIG_CACHE=/home/node/.dsh/npm-cache \
    DISPLAY=:99 \
    XDG_RUNTIME_DIR=/tmp/runtime-node \
    CHROME_BIN=/usr/local/bin/chromium-docker \
    CHROME_PATH=/usr/local/bin/chromium-docker \
    BROWSER=/usr/local/bin/chromium-docker \
    PUPPETEER_EXECUTABLE_PATH=/usr/local/bin/chromium-docker \
    XDG_CACHE_HOME=/tmp/.cache \
    XDG_CONFIG_HOME=/tmp/.config \
    XDG_DATA_HOME=/tmp/.local/share \
    GH_CONFIG_DIR=/home/node/.dsh/gh \
    GLAB_CONFIG_DIR=/home/node/.dsh/glab-cli

# The file bridge's own patch is always composed (see CMD), but its plugin
# reads this switch at startup: 0 keeps the plugin off and DSH's native-open
# settings stock. Set DSH_ALWAYS_ON=1 to enable it; DSH_ALWAYS_ON_CDN=0 also
# keeps its editor from loading Monaco from cdn.jsdelivr.net.
ENV DSH_ALWAYS_ON=0

COPY --chown=node:node web.cordis.patch.yml /opt/deepseek-harness/web.cordis.patch.yml

RUN mkdir -p "${DSH_HOME}" /workspace \
    && chown -R node:node "${DSH_HOME}" /workspace

USER node
WORKDIR /workspace

EXPOSE 3080 6080

# Keep source metadata after every filesystem-producing instruction so a new
# commit revision updates only image configuration instead of invalidating the
# large Debian/Chromium installation layers.
ARG IMAGE_VERSION=0.4.1-alpha.1-r2
ARG IMAGE_REVISION=unknown
LABEL org.opencontainers.image.title="DeepSeek Harness Docker (Community)" \
      org.opencontainers.image.description="Community container image for the DeepSeek Harness CLI, Web UI, and browser-accessible Chromium desktop" \
      org.opencontainers.image.source="https://github.com/runzhliu/deepseek-harness-docker" \
      org.opencontainers.image.url="https://github.com/runzhliu/deepseek-harness-docker" \
      org.opencontainers.image.documentation="https://aik8s.run/ai-k8s/rag-agent/deepseek-harness-runtime-containerization/" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${IMAGE_VERSION}" \
      org.opencontainers.image.revision="${IMAGE_REVISION}" \
      io.github.runzhliu.deepseek-harness.base-image="${NODE_IMAGE}" \
      io.github.runzhliu.deepseek-harness.debian-codename="trixie" \
      io.github.runzhliu.deepseek-harness.chromium.flavor="${CHROMIUM_FLAVOR}" \
      io.github.runzhliu.deepseek-harness.chromium.ungoogled.version="${UNGOOGLED_CHROMIUM_VERSION}" \
      io.github.runzhliu.deepseek-harness.browser-use.provider="playwright-mcp" \
      io.github.runzhliu.deepseek-harness.browser-use.mode="attach" \
      io.github.runzhliu.deepseek-harness.upstream.repository="https://github.com/deepseek-ai/deepseek-harness" \
      io.github.runzhliu.deepseek-harness.upstream.release="https://github.com/deepseek-ai/deepseek-harness/releases/tag/dsh-v${DSH_VERSION}" \
      io.github.runzhliu.deepseek-harness.upstream.npm="@deepseek-ai/dsh@${DSH_VERSION}"

# The CLI mounts a config-only HMR watcher after profile boot. Scope Node's
# internal-module access flag to the dsh process instead of exporting it via
# NODE_OPTIONS to every child process the agent starts.
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/deepseek-harness-entrypoint"]
CMD ["web", "--patch", "/opt/deepseek-harness/plugins/dsh-always-on/cordis.patch.yml", "--patch", "/opt/deepseek-harness/web.cordis.patch.yml", "--no-open"]
