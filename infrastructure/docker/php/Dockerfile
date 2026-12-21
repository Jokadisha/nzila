# Compiler React hors du conteneur PHP.
FROM node:24.14.0-alpine AS admin
# Isoler la compilation de la vue.
WORKDIR /ui
# Respecter les versions verrouillées.
COPY apps/backend/resources/admin/package*.json ./
# Installer les dépendances avant de copier les sources.
RUN npm ci --ignore-scripts --no-fund
# Inclure seulement le portail.
COPY apps/backend/resources/admin/ ./
# Tester puis produire les ressources statiques.
RUN npm test && npm run build
FROM composer:2.9.3 AS composer
FROM php:8.4.27-fpm-bookworm AS base
RUN apt-get update && apt-get install -y --no-install-recommends libpq-dev libzip-dev unzip git libfcgi-bin \
 && docker-php-ext-install pdo_pgsql pcntl bcmath zip opcache \
 && pecl install redis-6.2.0 && docker-php-ext-enable redis \
 && rm -rf /var/lib/apt/lists/*
COPY --from=composer /usr/bin/composer /usr/local/bin/composer
WORKDIR /srv
COPY --chown=www-data:www-data apps/backend/ .
RUN mkdir -p storage/framework/cache/data storage/framework/sessions storage/framework/views storage/logs bootstrap/cache \
 && chown -R www-data:www-data storage bootstrap/cache \
 && cp "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini" \
 && printf '[www]\nping.path = /ping\n' >> /usr/local/etc/php-fpm.d/zz-nzila.conf
# Donner à Composer un répertoire inscriptible sans ouvrir les droits sur /srv.
RUN install -d -o www-data -g www-data /srv/vendor
USER www-data
ENV COMPOSER_HOME=/tmp/composer
FROM base AS development
# Servir le portail seulement dans le profil local.
COPY --from=admin /ui/dist /srv/resources/admin/dist
RUN composer install --prefer-dist --no-interaction --optimize-autoloader
FROM base AS production
RUN composer install --prefer-dist --no-dev --no-interaction --optimize-autoloader
