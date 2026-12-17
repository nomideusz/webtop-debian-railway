FROM linuxserver/webtop:debian-kde-f57a7505-ls209

# Debian's security update reaches apt before LinuxServer's weekly rebuild does, so take it here
# (DSA-6705-1, Chromium 156.0.8078.149). The package brings its own launcher back, so point it at
# LinuxServer's wrapper again, as their Dockerfile does: without the wrapper's --no-sandbox
# Chromium can't start in a container.
# CHROMIUM_MIN is the version this build must reach. Raise it with every Debian Chromium update:
# the Actions layer cache otherwise reuses the old apt layer and ships the old Chromium (it did on
# 12-11, still .129). The build fails if apt installs anything older.
ARG CHROMIUM_MIN=156.0.8078.149-1~deb13u1
RUN apt-get update && apt-get install -y --only-upgrade chromium chromium-common chromium-l10n && rm -rf /var/lib/apt/lists/* \
 && dpkg --compare-versions "$(dpkg-query -W -f='${Version}' chromium)" ge "$CHROMIUM_MIN" \
 && sed -i 's#^Exec=[^ ]*#Exec=/usr/local/bin/wrapped-chromium#g' /usr/share/applications/chromium.desktop

# Upstream starts Xvfb with a 15360x8640 screen, which pins ~600 MB for the
# framebuffer alone and OOM-kills the desktop on Railway's 512 MB Trial plan.
# 4K is plenty; Selkies still resizes the desktop to the browser window.
ENV MAX_RES=3840x2160

# ponytail: one custom-init script adds an unauthenticated /healthcheck
# location for Railway's healthcheck prober; everything else is stock.
COPY root/ /
RUN chmod +x /railway-gate.sh /custom-cont-init.d/20-healthcheck /custom-services.d/drop-file-cache /usr/local/bin/drop-file-cache

# Free plan (0.5 GB): serve a "needs 1 GB" page instead of starting the desktop (see railway-gate.sh).
# There KDE's plasmashell is OOM-killed on first boot or when a viewer connects, leaving a black
# screen with no panel while the deploy looks healthy.
ENTRYPOINT ["/railway-gate.sh"]
