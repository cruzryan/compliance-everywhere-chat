# Libredesk, pinned — and built from source, because we carry one patch.
#
# WHY WE COMPILE NOW. Upstream's widget renders no avatar next to a message,
# only "Name • time" text. With several people answering one thread, the
# visitor cannot see at a glance who replied, and the header (which Libredesk
# drives off the assignee) brands the whole conversation with one person. The
# header half is config — see README § Branding — but the per-message avatar
# needs the widget's Vue source, and the widget is stuffbin'd into the Go
# binary, so there is no asset to swap in the published image. Hence: clone
# the pinned tag, apply patches/*.patch, build.
#
# COST, stated plainly: every upgrade is now clone + patch + rebuild, and a
# patch that no longer applies fails the build (loudly, which is what we want
# — a silently dropped patch would ship a regression). Keep patches minimal
# and upstream-shaped so they rebase cleanly; better still, get them merged
# upstream and delete them from here.
#
# AGPL-3.0 §13: this is a modified version served over a network, so the
# corresponding source must be offered to the people using it. The patch set
# in ./patches is that modification, in full.
#
# PIN, don't float. Libredesk ships roughly weekly and migrations run on
# boot. Bump LIBREDESK_VERSION deliberately, read the release notes, confirm
# a fresh pg_dump exists (README § Upgrading), and re-check the patches.
ARG LIBREDESK_VERSION=v2.7.0

# ---------------------------------------------------------------- frontend
FROM node:22-alpine AS frontend
ARG LIBREDESK_VERSION
RUN apk add --no-cache git
RUN corepack enable && corepack prepare pnpm@9.15.3 --activate
WORKDIR /src
RUN git clone --depth 1 --branch "${LIBREDESK_VERSION}" \
    https://github.com/abhinavxd/libredesk.git .

# Our patches. `git apply` (not `patch`) so a drifted hunk is a hard error.
COPY patches/ /patches/
RUN for p in /patches/*.patch; do echo "applying $p"; git apply --verbose "$p"; done

WORKDIR /src/frontend
RUN pnpm install --frozen-lockfile
RUN VITE_APP_VERSION="${LIBREDESK_VERSION}" pnpm build:main \
 && VITE_APP_VERSION="${LIBREDESK_VERSION}" pnpm build:widget

# ----------------------------------------------------------------- backend
FROM golang:1.27-alpine AS backend
ARG LIBREDESK_VERSION
RUN apk add --no-cache git
WORKDIR /src
COPY --from=frontend /src /src

# stuffbin appends the static tree (built frontends, i18n, schema.sql) to the
# binary; the server reads it back at boot. Same tool and same file list the
# upstream Makefile uses — we only skip its `go build -a`, which rebuilds the
# whole stdlib for no benefit here.
RUN go install github.com/knadh/stuffbin/...@latest
RUN CGO_ENABLED=0 go build \
      -ldflags="-X 'main.buildString=${LIBREDESK_VERSION} (hackzero: patches/)' \
                -X 'main.versionString=${LIBREDESK_VERSION}' \
                -X 'github.com/abhinavxd/libredesk/internal/version.Version=${LIBREDESK_VERSION}' \
                -s -w" \
      -o libredesk cmd/*.go \
 && stuffbin -a stuff -in libredesk -out libredesk \
      frontend/dist i18n schema.sql static

# ------------------------------------------------------------------- image
FROM alpine:3.24
RUN apk --no-cache add ca-certificates tzdata

WORKDIR /libredesk

COPY --from=backend /src/libredesk /libredesk/libredesk

# Baseline config. Secrets and environment-specific values are NOT in here;
# they arrive as LIBREDESK_* env vars and Fly secrets, which override these.
COPY config.toml /libredesk/config.toml
COPY entrypoint.sh /libredesk/entrypoint.sh

# Do NOT add a `USER` directive here. The upstream image defines no unprivileged
# user, so `USER libredesk` makes Fly's init fail with
# `couldn't find user "libredesk"` and the machine crash-loops to its restart
# cap before it ever runs the entrypoint. Inherit whatever user upstream sets.
RUN chmod +x /libredesk/entrypoint.sh /libredesk/libredesk

EXPOSE 9000

ENTRYPOINT ["/libredesk/entrypoint.sh"]
