# syntax=docker/dockerfile:1.6

# -----------------------------------------------------------------------------
# HolyMeds — production Dockerfile for Render (or any Docker host)
#
# Stage 1: build  — installs full deps, compiles client (Vite) + server (esbuild)
# Stage 2: runner — slim image with only the built artifacts + production deps
#
# Required env at runtime (set in Render dashboard):
#   NODE_ENV=production
#   PORT=10000                  (Render sets this automatically; we just respect it)
#   DB_PATH=/var/data/data.db   (persistent disk mount, set in Render)
#   GMAIL_USER=…                (optional — only if email-based codes are wired)
#   GMAIL_APP_PASSWORD=…        (optional — 16-char Gmail app password)
# -----------------------------------------------------------------------------

# ---------- Stage 1: build ----------
FROM node:20-bookworm-slim AS build

WORKDIR /app

# Build tools needed to compile better-sqlite3 native module
RUN apt-get update \
 && apt-get install -y --no-install-recommends python3 make g++ ca-certificates \
 && rm -rf /var/lib/apt/lists/*

# Install all deps (including dev) for the build step
COPY package.json package-lock.json ./
RUN npm ci

# Copy the rest of the source and build
COPY . .
RUN npm run build

# Prune dev deps so we can copy a slim node_modules into the runner
RUN npm prune --omit=dev


# ---------- Stage 2: runner ----------
FROM node:20-bookworm-slim AS runner

WORKDIR /app

ENV NODE_ENV=production \
    DB_PATH=/var/data/data.db

# Pull only what's needed to run the server
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/dist ./dist
COPY --from=build /app/package.json ./package.json

# Create the persistent-disk mount point so the app can start even before
# Render attaches the volume (it will overlay /var/data at boot).
RUN mkdir -p /var/data

# Render sets PORT dynamically (usually 10000). Our server already reads it.
EXPOSE 10000

CMD ["node", "dist/index.cjs"]
