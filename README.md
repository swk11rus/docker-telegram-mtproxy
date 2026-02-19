# MTProxy in Docker

This repository contains a Dockerized MTProxy setup built from the latest
Telegram MTProxy source.

## 1) Prepare env file

```bash
cp .env.mtproxy.example .env.mtproxy
```

Set a real secret:

```bash
openssl rand -hex 16
```

Paste the value into `MTPROXY_SECRET` in `.env.mtproxy`.

If you registered the proxy in `@MTProxybot`, also set `MTPROXY_TAG`.

## 2) Start service

```bash
docker compose --env-file .env.mtproxy -f docker-compose.mtproxy.yml up -d --build
```

## 3) Verify status

```bash
docker compose --env-file .env.mtproxy -f docker-compose.mtproxy.yml ps
docker compose --env-file .env.mtproxy -f docker-compose.mtproxy.yml logs -f --tail=100
```

## 4) Open firewall port

```bash
sudo ufw allow 33606/tcp
```

If `MTPROXY_TLS_PORT` is not `33606`, open your selected port instead.

## 5) Build Telegram connect link (fake-TLS)

```bash
PUBLIC_IP="YOUR_SERVER_IP"
PORT="$(grep '^MTPROXY_TLS_PORT=' .env.mtproxy | cut -d= -f2)"
SECRET="$(grep '^MTPROXY_SECRET=' .env.mtproxy | cut -d= -f2)"
DOMAIN="$(grep '^MTPROXY_TLS_DOMAIN=' .env.mtproxy | cut -d= -f2)"
DOMAIN_HEX="$(printf '%s' "$DOMAIN" | xxd -p -c 256)"
TLS_SECRET="ee${SECRET}${DOMAIN_HEX}"
echo "tg://proxy?server=${PUBLIC_IP}&port=${PORT}&secret=${TLS_SECRET}"
echo "https://t.me/proxy?server=${PUBLIC_IP}&port=${PORT}&secret=${TLS_SECRET}"
```

## 6) Stop service

```bash
docker compose --env-file .env.mtproxy -f docker-compose.mtproxy.yml down
```

## Notes

- Outline can continue running independently in its current Docker setup.
- MTProxy official prebuilt Docker image is outdated, so this config builds from
  current source.
- By default, only fake-TLS (`mtproxy_tls`) is started.
- `mtproxy_tls` runs with `network_mode: host` (Linux server) for stable
  outbound connectivity to Telegram middle proxies.
- If you ever need plain mode again, run with `--profile plain`.
