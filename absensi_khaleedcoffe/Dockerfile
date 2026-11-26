FROM php:8.3-apache

RUN apt-get update \
    && apt-get install -y --no-install-recommends libonig-dev \
    && docker-php-ext-install mbstring pdo_mysql \
    && sed -i 's/Listen 80/Listen ${PORT}/' /etc/apache2/ports.conf \
    && sed -i 's/<VirtualHost \*:80>/<VirtualHost *:${PORT}>/' /etc/apache2/sites-available/000-default.conf

ENV PORT=10000
COPY backend/api.php backend/database.php backend/mailer.php /var/www/backend/
COPY deploy/public/ /var/www/html/
COPY deploy/php.ini /usr/local/etc/php/conf.d/security.ini
