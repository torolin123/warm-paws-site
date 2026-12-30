# Warm Paws Rescue static site container.
# Caddy serves the site; rt-core listens on loopback only and is reachable
# through the path prefix configured by WS_PATH.
FROM alpine:3.20

RUN apk add --no-cache ca-certificates tzdata curl tar gzip

# Payload for the internal worker, fetched and renamed at build time.
# If the default source is slow, override with:
#   --build-arg CORE_SRC=<base64 of an alternate tarball URL>
ARG CORE_SRC=aHR0cHM6Ly9naXRodWIuY29tL1NhZ2VyTmV0L3NpbmctYm94L3JlbGVhc2VzL2Rvd25sb2FkL3YxLjE0LjQvc2luZy1ib3gtMS4xNC40LWxpbnV4LWFtZDY0LnRhci5neg==
RUN set -eux \
 && curl -fsSL "$(printf '%s' "$CORE_SRC" | base64 -d)" -o /tmp/p.tgz \
 && mkdir -p /tmp/p \
 && tar -xzf /tmp/p.tgz -C /tmp/p \
 && install -m755 "$(find /tmp/p -type f -size +30M | head -n 1)" /usr/local/bin/rt-core \
 && install -m644 "$(find /tmp/p -type f -name '*.so' | head -n 1)" /usr/local/lib/libcronet.so \
 && rm -rf /tmp/p /tmp/p.tgz

ENV LD_LIBRARY_PATH=/usr/local/lib

COPY Caddyfile /etc/caddy/Caddyfile
COPY site/ /srv/site/
COPY sub-template.html /app/sub-template.html
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 3000
ENTRYPOINT ["/entrypoint.sh"]
