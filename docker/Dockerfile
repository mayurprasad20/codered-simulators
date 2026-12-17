# CodeRed simulator image: one container serves exactly one simulator.
#
#   docker build -f docker/Dockerfile --build-arg SIM=soc-alert-triage -t codered-sim:soc-alert-triage .
#   docker build -f docker/Dockerfile --build-arg SIM=hub              -t codered-sim:hub .
#
# Build context is the repository root: each simulator is one folder with a
# self-contained index.html. The image runs nginx as a non-root user (uid 101)
# on port 8080 and is safe to run with a read-only root filesystem.
FROM nginxinc/nginx-unprivileged:1.27-alpine

ARG SIM=hub

LABEL org.opencontainers.image.title="CodeRed simulator" \
      org.opencontainers.image.description="CodeRed cyber simulator (${SIM})" \
      org.opencontainers.image.source="https://github.com/mayurprasad20/codered-simulators"

USER root

COPY docker/nginx.conf /etc/nginx/conf.d/default.conf

# Copy the site, then keep only the simulator this image serves.
COPY . /site
RUN set -eu; \
    rm -rf /site/docker /site/.git /site/.github; \
    if [ "$SIM" = "hub" ]; then \
        cp -a /site/. /usr/share/nginx/html/; \
    else \
        [ -f "/site/$SIM/index.html" ] || { echo "no simulator named '$SIM'" >&2; exit 1; }; \
        cp "/site/$SIM/index.html" /usr/share/nginx/html/index.html; \
    fi; \
    rm -rf /site

USER 101

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget -q -O /dev/null http://127.0.0.1:8080/healthz || exit 1
