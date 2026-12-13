# ==============================================================================
# MyDay Laravel 13 Backend - Production Multi-Stage Dockerfile
# Stage 1: Dependency resolution with Composer
# Stage 2: Hardened, production-optimized PHP 8.4-FPM Alpine runtime
# ==============================================================================

# ------------------------------------------------------------------------------
# Stage 1: Build Dependencies
# ------------------------------------------------------------------------------
FROM composer:2 AS vendor

WORKDIR /app

# Copy Composer manifests
COPY composer.json composer.lock ./

# Install production dependencies without running scripts
RUN composer install \
    --no-dev \
    --no-interaction \
    --prefer-dist \
    --ignore-platform-reqs \
    --optimize-autoloader \
    --no-scripts

# ------------------------------------------------------------------------------
# Stage 2: Production PHP-FPM Image
# ------------------------------------------------------------------------------
FROM php:8.4-fpm-alpine

LABEL maintainer="MyDay DevOps Team <devops@myday.app>"
LABEL description="Production PHP 8.4-FPM runtime for MyDay ecosystem"

WORKDIR /var/www/html

# Configure system timezone to Asia/Phnom_Penh
ENV TZ=Asia/Phnom_Penh
RUN apk add --no-cache tzdata \
    && cp /usr/share/zoneinfo/${TZ} /etc/localtime \
    && echo "${TZ}" > /etc/timezone

# Install system dependencies and build libraries
RUN apk add --no-cache \
    curl \
    git \
    unzip \
    libzip-dev \
    libpng-dev \
    libjpeg-turbo-dev \
    freetype-dev \
    libxml2-dev \
    oniguruma-dev \
    linux-headers \
    $PHPIZE_DEPS

# Configure and compile core PHP extensions
RUN docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) \
        pdo_mysql \
        bcmath \
        mbstring \
        xml \
        zip \
        pcntl \
        opcache \
        gd

# Install and activate phpredis extension
RUN pecl install redis \
    && docker-php-ext-enable redis \
    && rm -rf /tmp/pear

# Purge build toolchain to minimize final image attack surface
RUN apk del $PHPIZE_DEPS

# Copy Composer executable
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

# Copy application source tree
COPY . /var/www/html

# Copy pre-built vendor dependencies
COPY --from=vendor /app/vendor /var/www/html/vendor

# Re-dump classmap with complete codebase for classmap-authoritative resolution
RUN composer dump-autoload --optimize --no-dev --classmap-authoritative

# Copy optimized php.ini and opcache configurations
COPY docker/php/opcache.ini /usr/local/etc/php/conf.d/opcache.ini
COPY docker/php/custom.ini /usr/local/etc/php/conf.d/custom.ini

# Install entrypoint script
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# Establish secure permissions for web user
RUN chown -R www-data:www-data /var/www/html/storage /var/www/html/bootstrap/cache \
    && chmod -R 775 /var/www/html/storage /var/www/html/bootstrap/cache

EXPOSE 9000

ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["php-fpm"]
