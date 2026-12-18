FROM node:24-bookworm-slim AS build
WORKDIR /web
COPY web/package*.json ./
RUN npm ci
COPY web/src ./src
COPY web/public ./public
COPY web/next.config.mjs web/postcss.config.mjs web/tsconfig.json ./
ENV API_URL=http://api:8137 NEXT_TELEMETRY_DISABLED=1
RUN npm run build && npm prune --omit=dev
FROM node:24-bookworm-slim
WORKDIR /web
COPY --from=build --chown=node:node /web ./
ENV API_URL=http://api:8137 NEXT_TELEMETRY_DISABLED=1 NODE_ENV=production
USER node
CMD ["npm","start"]
