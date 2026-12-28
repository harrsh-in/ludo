FROM node:26-alpine@sha256:5f34ae846dc28d3666d2929d94301a3cf79ca946c36f467525ee869dfb171e33 AS base
WORKDIR /app

FROM base AS build
# The version is the one of "packageManager" in package.json.
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN npm install --global "$(node --print 'require("./package.json").packageManager')" && pnpm install --frozen-lockfile
COPY tsconfig.json tsup.config.ts ./
COPY scripts scripts
COPY src src
RUN pnpm run build && CI=true pnpm prune --prod

FROM base
COPY package.json ./
COPY drizzle drizzle
COPY --from=build /app/node_modules node_modules
COPY --from=build /app/dist dist
USER node
CMD ["node", "--enable-source-maps", "dist/index.js"]
