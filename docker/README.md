# CodeRed simulators on Docker

Every simulator in this repository is one static `index.html`. This folder
packages each of them as its own container, so a lab can be handed to one
student, restarted when they want a clean run, and moved to another host
without touching the page itself.

Nothing in the page changes. The container only decides which single
simulator it serves.

## One image, one simulator per container

`Dockerfile` builds one image per simulator, selected at build time:

```bash
docker build -f docker/Dockerfile --build-arg SIM=soc-alert-triage -t codered-sim:soc-alert-triage .
docker run -d -p 8091:8080 codered-sim:soc-alert-triage
```

`SIM=hub` builds the top page with every simulator and the streak page inside
it, for a single-port mirror of the public site.

The image is `nginx-unprivileged`: nginx runs as uid 101, listens on 8080, and
the container runs with a read-only root filesystem, no capabilities and
`no-new-privileges`. It also carries a `/healthz` endpoint, so an orchestrator
can tell a live lab from a dead one:

```bash
curl -fsS http://localhost:8091/healthz   # ok
```

Images are small (about 50 MB, mostly the nginx base) and idle at roughly
5 MB of memory per container.

## The whole estate at once

```bash
docker compose -f docker/docker-compose.yml up -d --build
docker compose -f docker/docker-compose.yml ps
```

| Port | Lab |
| ---- | --- |
| 8090 | hub (all simulators + streak) |
| 8091 | soc-alert-triage |
| 8092 | phishing-email-analysis |
| 8093 | ransomware-response |
| 8094 | web-log-attack-hunt |
| 8095 | network-traffic-analysis |
| 8096 | vulnerability-triage |
| 8097 | cloud-misconfiguration-hunt |
| 8098 | account-takeover-investigation |
| 8099 | sql-injection-lab |
| 8100 | streak |

Ports are defaults. Change the left-hand side in `docker-compose.yml` to move
a lab, or use `spawn.sh` below to give a student their own port.

## One instance per student

Run the script with `sh`: the repository is published without the executable bit, so `./docker/spawn.sh` would fail with a permission error.

`spawn.sh` starts a named container per student per lab on a free port, so two
students never share a page and one student's run does not affect another's.

```bash
sh docker/spawn.sh up soc-alert-triage mayur     # prints the student's URL
sh docker/spawn.sh ls                            # every instance, its lab, student and URL
sh docker/spawn.sh reset soc-alert-triage mayur  # clean instance, same URL
sh docker/spawn.sh down soc-alert-triage mayur   # remove it
sh docker/spawn.sh gc 6                          # drop instances older than 6 hours
```

`reset` removes the container and starts a new one. That is a complete reset:
the simulator keeps its state in the student's browser, not in the container,
so a fresh container serves a fresh run.

Instances bind to `127.0.0.1` by default. Set `BIND=0.0.0.0` (or a private
interface) to reach them from outside the host, and put them behind the same
reverse proxy and lead gate as the public site.

## Updating a lab

```bash
git pull
sh docker/spawn.sh build soc-alert-triage
```

or, for the compose estate:

```bash
git pull
docker compose -f docker/docker-compose.yml up -d --build
```

Rebuilding one simulator does not touch the others.

## Security notes

These simulators are static pages: no server-side code, no database, no user
input that reaches the container. A container here cannot be attacked through
the page.

That is not true of the deliberately vulnerable labs (Juice Shop, DVWA, the
Kestrel Freight pen-test target). Those are meant to be broken into, so they
must not sit on the same network as anything you care about:

- bind them to `127.0.0.1` or a private network, never to a public interface
- give them their own Docker network and no egress
- put an authenticating proxy in front before any student reaches one
- assume anything running inside them is compromised

The container-level protections used here (non-root, read-only root filesystem,
no capabilities, `no-new-privileges`, a memory cap) are the same protections
the vulnerable labs should carry, on top of their own isolation.

## What is not in here

- The lead gate and HTTPS for the public site: that is the edge proxy's job.
- A shared leaderboard: it needs a server-side store, which is a separate
  decision.
- The VAPT and pen-test targets: they are separate images with their own
  isolation rules, added to this folder as they land.
