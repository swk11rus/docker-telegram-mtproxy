FROM debian:bookworm-slim AS build

ARG DEBIAN_FRONTEND=noninteractive
ARG MTPROXY_REF=master

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    ca-certificates \
    git \
    build-essential \
    libssl-dev \
    zlib1g-dev \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /src
RUN git clone --depth=1 --branch "${MTPROXY_REF}" https://github.com/TelegramMessenger/MTProxy.git .
RUN make -j"$(nproc)"

FROM debian:bookworm-slim

ARG DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    procps \
  && rm -rf /var/lib/apt/lists/* \
  && useradd -r -u 10001 -m -d /nonexistent -s /usr/sbin/nologin mtproxy

COPY --from=build /src/objs/bin/mtproto-proxy /usr/local/bin/mtproto-proxy
COPY entrypoint.sh /usr/local/bin/entrypoint.sh

RUN chmod +x /usr/local/bin/entrypoint.sh \
  && mkdir -p /data \
  && chown -R mtproxy:mtproxy /data

USER mtproxy
EXPOSE 8443/tcp

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

