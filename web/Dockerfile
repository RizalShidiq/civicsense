FROM php:8.2-apache

RUN apt-get update && apt-get install -y --no-install-recommends \
        curl \
        libpng-dev \
        libjpeg62-turbo-dev \
        libwebp-dev \
        libfreetype6-dev \
        libcurl4-openssl-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg --with-webp \
    && docker-php-ext-install -j$(nproc) pdo pdo_mysql gd curl \
    && a2enmod rewrite headers \
    && rm -rf /var/lib/apt/lists/*

# Configure PHP upload and security defaults
RUN { \
      echo "file_uploads = On"; \
      echo "upload_max_filesize = 50M"; \
      echo "post_max_size = 55M"; \
      echo "expose_php = Off"; \
      echo "display_errors = Off"; \
      echo "log_errors = On"; \
    } > /usr/local/etc/php/conf.d/civicsense.ini

# Harden Apache server tokens and allow .htaccess overrides inside /var/www/html
RUN sed -i 's/AllowOverride None/AllowOverride All/g' /etc/apache2/apache2.conf \
    && { \
      echo "ServerTokens Prod"; \
      echo "ServerSignature Off"; \
    } > /etc/apache2/conf-available/civicsense-security.conf \
    && a2enconf civicsense-security

# Bind Apache dynamically to $PORT (defaults to 80) for Vercel Container Runtime & Docker Compose
RUN printf '#!/bin/sh\nset -e\nPORT="${PORT:-80}"\nsed -ri "s/Listen [0-9]+/Listen ${PORT}/" /etc/apache2/ports.conf\nsed -ri "s/<VirtualHost \\*:[0-9]+>/<VirtualHost *:${PORT}>/" /etc/apache2/sites-available/000-default.conf\nexec apache2-foreground\n' > /usr/local/bin/civicsense-entrypoint.sh \
    && chmod +x /usr/local/bin/civicsense-entrypoint.sh

WORKDIR /var/www/html
COPY . /var/www/html

RUN chown -R www-data:www-data /var/www/html/uploads \
    && chmod -R 755 /var/www/html/uploads

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
    CMD sh -c 'curl -fsS "http://localhost:${PORT:-80}/api/health.php" || exit 1'

CMD ["/usr/local/bin/civicsense-entrypoint.sh"]
