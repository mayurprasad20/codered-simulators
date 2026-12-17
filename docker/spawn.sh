#!/bin/sh
# CodeRed per-student simulator instances.
#
# One container per student per lab, each on its own port, so two students
# never share a page. "reset" throws the container away and starts a clean one,
# which is all a static simulator needs: its state lives in the student's
# browser, not in the container.
#
#   sh docker/spawn.sh build soc-alert-triage      # build one image (once)
#   sh docker/spawn.sh up soc-alert-triage mayur   # start a student's instance
#   sh docker/spawn.sh ls                          # every running instance + URL
#   sh docker/spawn.sh reset soc-alert-triage mayur
#   sh docker/spawn.sh down soc-alert-triage mayur
#   sh docker/spawn.sh gc 6                        # drop instances older than 6h
#
# Instances bind to 127.0.0.1 by default. Pass a bind address as BIND=0.0.0.0
# (or a private interface) to reach them from outside the host.

set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
IMAGE_PREFIX=${IMAGE_PREFIX:-codered-sim}
BIND=${BIND:-127.0.0.1}
MEM=${MEM:-128m}

die() { echo "error: $*" >&2; exit 1; }

need_sim() { [ $# -ge 1 ] || die "which simulator? e.g. soc-alert-triage, phishing-email-analysis, hub"; }
need_student() { [ $# -ge 2 ] || die "which student? any short slug, e.g. mayur or cohort2-14"; }

cname() { echo "cr-sim-$1-$2"; }

cmd_build() {
    need_sim "$@"
    sim=$1
    docker build -f "$ROOT/docker/Dockerfile" --build-arg "SIM=$sim" -t "$IMAGE_PREFIX:$sim" "$ROOT"
}

cmd_up() {
    need_sim "$@"; need_student "$@"
    sim=$1; who=$2; name=$(cname "$sim" "$who")
    docker image inspect "$IMAGE_PREFIX:$sim" >/dev/null 2>&1 || cmd_build "$sim"
    if docker container inspect "$name" >/dev/null 2>&1; then
        docker start "$name" >/dev/null
    else
        docker run -d --name "$name" \
            --label "cr.sim=$sim" --label "cr.student=$who" \
            --restart unless-stopped \
            --read-only --tmpfs /tmp --tmpfs /var/cache/nginx \
            --cap-drop ALL --security-opt no-new-privileges \
            --memory "$MEM" \
            -p "$BIND::8080" \
            "$IMAGE_PREFIX:$sim" >/dev/null
    fi
    port=$(docker port "$name" 8080/tcp | head -1 | sed 's/.*://')
    echo "$name  http://$BIND:$port/"
}

cmd_reset() {
    need_sim "$@"; need_student "$@"
    sim=$1; who=$2; name=$(cname "$sim" "$who")
    docker rm -f "$name" >/dev/null 2>&1 || true
    cmd_up "$sim" "$who"
}

cmd_down() {
    need_sim "$@"; need_student "$@"
    docker rm -f "$(cname "$1" "$2")" >/dev/null
}

cmd_ls() {
    docker ps --filter "label=cr.sim" \
        --format '{{.Names}}\t{{.Label "cr.sim"}}\t{{.Label "cr.student"}}\t{{.Ports}}\t{{.Status}}'
}

cmd_gc() {
    hours=${1:-6}
    now=$(date +%s)
    docker ps --filter "label=cr.sim" --format '{{.Names}}' | while read -r name; do
        started=$(docker inspect -f '{{.State.StartedAt}}' "$name" 2>/dev/null || echo "")
        [ -n "$started" ] || continue
        started_s=$(date -d "$started" +%s 2>/dev/null || echo "$now")
        if [ $((now - started_s)) -gt $((hours * 3600)) ]; then
            echo "removing $name"
            docker rm -f "$name" >/dev/null
        fi
    done
}

cmd=${1:-}
[ -n "$cmd" ] || die "usage: $0 build|up|ls|reset|down|gc ..."
shift || true
case "$cmd" in
    build)  cmd_build "$@" ;;
    up)     cmd_up "$@" ;;
    reset)  cmd_reset "$@" ;;
    down)   cmd_down "$@" ;;
    ls)     cmd_ls ;;
    gc)     cmd_gc "$@" ;;
    *)      die "unknown command: $cmd" ;;
esac
