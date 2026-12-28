# Build context: repo root
FROM node:24.24.0-bookworm-slim@sha256:57701ab7c5e907b8a28c043c4ae5dad66156fc2016bc05602f07d688cf2c0202 AS build
WORKDIR /app

COPY package.json package-lock.json ./
COPY apps/website/package.json ./apps/website/
COPY apps/booking/package.json ./apps/booking/
RUN npm ci

COPY apps/website ./apps/website

ARG VITE_BOOKING_URL=/book
ENV VITE_BOOKING_URL=$VITE_BOOKING_URL

WORKDIR /app/apps/website
RUN npm run build

FROM nginx:stable-alpine@sha256:83cc137be6094da4a311e2882a048eb15d463ff06250f4c05dd611d27468bdce
COPY infra/docker/website/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/apps/website/dist /usr/share/nginx/html

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=5 \
  CMD wget -qO- http://127.0.0.1/ >/dev/null || exit 1
