# ==============================================================================
# MyDay React 19 Frontend - Multi-Stage Production Dockerfile
# Stage 1: Build production bundle using Node.js 20 Alpine
# Stage 2: Serve optimized assets via high-performance Nginx 1.27 Alpine
# ==============================================================================

# ------------------------------------------------------------------------------
# Stage 1: Build Stage
# ------------------------------------------------------------------------------
FROM node:20-alpine AS builder

WORKDIR /app

# Set timezone
ENV TZ=Asia/Phnom_Penh
RUN apk add --no-cache tzdata

# Install dependencies using clean install
COPY package*.json ./
RUN npm ci

# Copy source code and build production bundle
COPY . .

# Pass build-time API base URL (defaults to relative /api/v1 for unified reverse proxy)
ARG VITE_API_BASE_URL=/api/v1
ENV VITE_API_BASE_URL=$VITE_API_BASE_URL

RUN npm run build

# ------------------------------------------------------------------------------
# Stage 2: Production Nginx Server
# ------------------------------------------------------------------------------
FROM nginx:1.27-alpine

LABEL maintainer="MyDay DevOps Team <devops@myday.app>"
LABEL description="Production Nginx static server for MyDay React 19 SPA"

ENV TZ=Asia/Phnom_Penh
RUN apk add --no-cache tzdata \
    && cp /usr/share/zoneinfo/${TZ} /etc/localtime \
    && echo "${TZ}" > /etc/timezone

# Clean default Nginx html content
RUN rm -rf /usr/share/nginx/html/*

# Copy compiled SPA dist from builder stage
COPY --from=builder /app/dist /usr/share/nginx/html

# Copy internal Nginx configuration
COPY nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 80

HEALTHCHECK --interval=20s --timeout=3s --retries=3 \
  CMD wget --quiet --tries=1 --spider http://localhost:80/ || exit 1

CMD ["nginx", "-g", "daemon off;"]
