#!/usr/bin/env bash

set -Eeuo pipefail

DATA_DIR="/data"

: "${MTPROXY_SECRET:?MTPROXY_SECRET is required and must contain exactly 32 hex chars}"
: "${MTPROXY_PORT:=8443}"
: "${MTPROXY_WORKERS:=1}"
: "${MTPROXY_TAG:=}"
: "${MTPROXY_STATS_PORT:=8888}"
: "${MTPROXY_FAKE_TLS_DOMAIN:=}"
: "${MTPROXY_EXTRA_ARGS:=}"

if ! [[ "${MTPROXY_SECRET}" =~ ^[0-9a-fA-F]{32}$ ]]; then
  echo "ERROR: MTPROXY_SECRET must contain exactly 32 hex characters." >&2
  exit 1
fi

mkdir -p "${DATA_DIR}"

refresh_or_keep_existing() {
  local url="$1"
  local out="$2"
  local tmp
  tmp="$(mktemp)"
  echo "Refreshing ${url} ..."
  if curl -fsSL "${url}" -o "${tmp}"; then
    mv "${tmp}" "${out}"
  else
    rm -f "${tmp}"
    if [[ -s "${out}" ]]; then
      echo "WARN: Failed to refresh ${url}; using existing ${out}" >&2
    else
      echo "ERROR: Failed to fetch ${url} and no local fallback file exists at ${out}" >&2
      exit 1
    fi
  fi
}

refresh_or_keep_existing "https://core.telegram.org/getProxySecret" "${DATA_DIR}/proxy-secret"
refresh_or_keep_existing "https://core.telegram.org/getProxyConfig" "${DATA_DIR}/proxy-multi.conf"

args=(
  -p "${MTPROXY_STATS_PORT}"
  -H "${MTPROXY_PORT}"
  -S "${MTPROXY_SECRET}"
  --aes-pwd "${DATA_DIR}/proxy-secret" "${DATA_DIR}/proxy-multi.conf"
)

if [[ -n "${MTPROXY_WORKERS}" && "${MTPROXY_WORKERS}" != "0" ]]; then
  args+=(-M "${MTPROXY_WORKERS}")
fi

if [[ -n "${MTPROXY_TAG}" ]]; then
  args+=(-P "${MTPROXY_TAG}")
fi

if [[ -n "${MTPROXY_FAKE_TLS_DOMAIN}" ]]; then
  args+=(-D "${MTPROXY_FAKE_TLS_DOMAIN}")
  echo "Starting MTProxy (fake-TLS domain: ${MTPROXY_FAKE_TLS_DOMAIN}) on tcp/${MTPROXY_PORT} with workers=${MTPROXY_WORKERS}"
else
  echo "Starting MTProxy on tcp/${MTPROXY_PORT} with workers=${MTPROXY_WORKERS}"
fi

if [[ -n "${MTPROXY_EXTRA_ARGS}" ]]; then
  # Intentionally split on spaces for CLI flags, e.g. "-v -v".
  # shellcheck disable=SC2206
  extra_args=( ${MTPROXY_EXTRA_ARGS} )
  args+=("${extra_args[@]}")
fi

exec /usr/local/bin/mtproto-proxy "${args[@]}"
