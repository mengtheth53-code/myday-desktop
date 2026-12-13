#!/bin/sh
set -e

echo "Starting MyDay container with role: [${CONTAINER_ROLE:-app}]..."

# Wait for MySQL database if host is configured
if [ -n "$DB_HOST" ]; then
    echo "Checking database connectivity ($DB_HOST:${DB_PORT:-3306})..."
    MAX_TRIES=30
    TRIES=0
    until php -r "
        try {
            new PDO('mysql:host=' . getenv('DB_HOST') . ';port=' . (getenv('DB_PORT') ?: '3306') . ';dbname=' . getenv('DB_DATABASE'), getenv('DB_USERNAME'), getenv('DB_PASSWORD'));
            exit(0);
        } catch (Exception \$e) {
            exit(1);
        }
    " 2>/dev/null; do
        TRIES=$((TRIES + 1))
        if [ $TRIES -ge $MAX_TRIES ]; then
            echo "Error: Database timed out after $MAX_TRIES attempts."
            exit 1
        fi
        echo "Waiting for database to become ready... (Attempt $TRIES/$MAX_TRIES)"
        sleep 2
    done
    echo "Database connection established!"
fi

# Ensure storage directories exist with proper write permissions
mkdir -p /var/www/html/storage/framework/cache/data \
         /var/www/html/storage/framework/sessions \
         /var/www/html/storage/framework/views \
         /var/www/html/storage/logs \
         /var/www/html/bootstrap/cache

chown -R www-data:www-data /var/www/html/storage /var/www/html/bootstrap/cache
chmod -R 775 /var/www/html/storage /var/www/html/bootstrap/cache

# Primary application container executes database migrations & cache optimization
if [ "$CONTAINER_ROLE" = "app" ] || [ -z "$CONTAINER_ROLE" ]; then
    echo "Clearing and warming application cache..."
    php artisan config:clear
    php artisan cache:clear
    php artisan view:clear
    php artisan route:clear

    echo "Running database migrations..."
    php artisan migrate --force --no-interaction

    echo "Optimizing framework for production..."
    php artisan config:cache
    php artisan route:cache
    php artisan view:cache
fi

echo "Handing over execution to: $@"
exec "$@"
