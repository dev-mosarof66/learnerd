# syntax=docker/dockerfile:1

# 1. Build: install everything and compile TypeScript.
FROM node:24-alpine AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY tsconfig.json tsconfig.build.json ./
COPY src ./src
RUN npm run build

# 2. Runtime: production dependencies and the compiled code. Listening clips
# come from object storage (npm run storage:upload-audio), not the image.
FROM node:24-alpine AS runtime
ENV NODE_ENV=production
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force
COPY --from=build /app/dist ./dist
# Without storage keys, Sora's generated greetings are cached here; the app runs as node.
RUN mkdir -p var/tts-cache && chown -R node:node var
USER node
EXPOSE 3000
# The same image runs the API (default), the worker and the migrations.
CMD ["node", "dist/server.js"]
