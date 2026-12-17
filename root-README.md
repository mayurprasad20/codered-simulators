# CodeRed Cyber Simulators

Static training simulators. Each folder is one self-contained index.html (no build step, no external calls). Serve any folder from any web server.

- soc-alert-triage: SOC Alert Triage: The Night Shift
- phishing-email-analysis: Phishing Email Analysis Lab
- ransomware-response: Ransomware Response: First 60 Minutes
- web-log-attack-hunt: Web Log Hunt: Spot the SQL Injection
- network-traffic-analysis: Network Traffic Analysis: Find the Odd Packets
- cloud-misconfiguration-hunt: Cloud Misconfiguration Hunt
- account-takeover-investigation: Account Takeover Investigation
- sql-injection-lab: SQL Injection Lab: Break the Login
- vulnerability-triage: Vulnerability Triage: What to Patch First

## Docker

Every simulator is also packaged as its own container: one image, one lab, one port, and a reset is a container restart. See [docker/README.md](docker/README.md).

```bash
docker compose -f docker/docker-compose.yml up -d --build
```

