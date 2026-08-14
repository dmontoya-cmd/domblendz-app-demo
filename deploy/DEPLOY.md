# Deploying the Dom.Blendz prototype

Live at **https://demo.thedominicmontoya.com**

## How it's wired

The prototype is a single static file. It's served by a small nginx container
that sits behind the shared **Traefik v3** front door on this box — the same
pattern every other site here uses.

```
Cloudflare edge (terminates TLS)
      │
      ▼
Traefik  :80/:443   ──routes Host(`demo.thedominicmontoya.com`)──▶  domblendz-demo (nginx:alpine)
      │                                                                    │
  traefik-public network                                        ../site  (read-only mount)
```

Two things worth knowing about this server:

- **The `/etc/nginx` configs are legacy.** The host `nginx` service is inactive;
  Traefik owns ports 80 and 443. Adding a site means adding a container with
  Traefik labels, not an nginx vhost.
- **Cloudflare terminates TLS.** Traefik presents its default self-signed cert to
  the Cloudflare edge, so the zone's SSL/TLS mode must be **Full** (not Full
  Strict) and the record must stay **proxied**. Traefik's `letsencrypt`
  certresolver can't complete its TLS-ALPN-01 challenge through the Cloudflare
  proxy — the label is kept only for consistency with the other services.

## DNS (one-time)

In Cloudflare, zone `thedominicmontoya.com`:

| Type | Name   | Content            | Proxy            |
|------|--------|--------------------|------------------|
| A    | `demo` | `<origin-server-ip>` | Proxied (orange) |

The record must stay proxied, so the origin IP is deliberately not recorded
here — read it off the server or the existing Cloudflare record.

Then confirm **SSL/TLS → Overview → Full**.

## Everyday use

Edit `app-demo.html`, then:

```bash
./deploy/publish.sh
```

That copies the file into `site/`, which is a live volume mount — the change is
served immediately, no restart. It prints the byte count and an HTTP status so
you know it landed.

## Container

```bash
docker compose -f deploy/docker-compose.yml up -d     # start
docker compose -f deploy/docker-compose.yml down      # stop
docker logs domblendz-demo --tail 50                  # logs
docker inspect domblendz-demo --format '{{.State.Health.Status}}'
```

Verify the route without waiting on DNS:

```bash
curl -sk --resolve demo.thedominicmontoya.com:443:127.0.0.1 \
  -o /dev/null -w '%{http_code}\n' https://demo.thedominicmontoya.com/
```

## Notes

- The demo sends `X-Robots-Tag: noindex, nofollow` and `Cache-Control: no-store`
  — it stays out of search results and a refresh always shows the current draft.
- It's publicly reachable by anyone with the URL. To put it behind a password,
  add a `basicauth` middleware to the router labels.
