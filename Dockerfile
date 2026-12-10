# GLPI L&L Solutions - Custom Docker Image (Fork-based)
# Based on official glpi-project/docker-images with PHP 8.5 (latest patched)
# and L&L Solutions customizations applied cleanly from ./llsolutions/

ARG BUILDER_IMAGE=php:8.5-cli-alpine
ARG APP_IMAGE=php:8.5-apache

#####
# Builder stage - Build GLPI assets, locales, and composer dependencies
#####
FROM ${BUILDER_IMAGE} AS builder

COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

RUN apk update \
  && apk add --no-cache bash patch gettext perl nodejs npm git unzip curl icu-dev \
  && docker-php-ext-configure intl \
  && docker-php-ext-install -j$(nproc) intl

RUN echo "memory_limit = 512M" >> /usr/local/etc/php/conf.d/docker-php-memory.ini

COPY --chown=www-data:www-data . /usr/src/glpi
RUN rm -rf /usr/src/glpi/.git /usr/src/glpi/llsolutions /usr/src/glpi/Dockerfile /usr/src/glpi/.dockerignore

USER www-data
RUN /usr/src/glpi/tools/build_glpi.sh

#####
# Application runtime stage
#####
FROM ${APP_IMAGE}

LABEL \
  org.opencontainers.image.title="GLPI L&L Solutions" \
  org.opencontainers.image.description="GLPI 11.0.x (PHP 8.5 latest patched) with L&L Solutions theme, login, and session customizations." \
  org.opencontainers.image.source="https://github.com/L-L-Solutions/glpi"

RUN apt-get update \
  && (for i in 1 2 3 4 5 6; do pecl install apcu && exit 0; echo "pecl apcu retry $i"; sleep 20; done; exit 1) \
  && docker-php-ext-enable apcu \
  && echo "apc.enable=1" >> /usr/local/etc/php/conf.d/docker-php-ext-apcu.ini \
  && apt-get install --assume-yes --no-install-recommends --quiet \
    libbz2-dev \
    libfreetype6-dev \
    libjpeg-dev \
    libpng-dev \
    libicu-dev \
    libldap2-dev \
    libxml2-dev \
    libzip-dev \
    supervisor \
    libcap2-bin \
    acl \
    default-mysql-client \
    iputils-ping \
  && docker-php-ext-install -j$(nproc) bz2 exif mysqli bcmath soap \
  && docker-php-ext-configure gd --with-freetype --with-jpeg \
  && docker-php-ext-install -j$(nproc) gd \
  && docker-php-ext-configure intl \
  && docker-php-ext-install -j$(nproc) intl \
  && docker-php-ext-configure ldap --with-libdir=lib/x86_64-linux-gnu/ \
  && docker-php-ext-install -j$(nproc) ldap \
  && docker-php-ext-configure zip \
  && docker-php-ext-install -j$(nproc) zip \
  && (for i in 1 2 3 4 5 6; do pecl install redis && exit 0; echo "pecl redis retry $i"; sleep 20; done; exit 1) \
  && docker-php-ext-enable redis \
  && a2enmod rewrite \
  && rm -rf /var/lib/apt/lists/*

RUN ln --symbolic "${PHP_INI_DIR}/php.ini-production" "${PHP_INI_DIR}/php.ini" \
  && setcap cap_net_bind_service=+ep /usr/sbin/apache2

# Official GLPI runtime configs (Apache, Supervisor, PHP base, entrypoint/scheduler)
COPY ./llsolutions/docker/files/etc/apache2/sites-available/000-default.conf /etc/apache2/sites-available/000-default.conf
COPY ./llsolutions/docker/files/etc/apache2/conf-available/zzz-glpi.conf /etc/apache2/conf-available/zzz-glpi.conf
COPY ./llsolutions/docker/files/etc/supervisor/ /etc/supervisor/
COPY ./llsolutions/docker/files/etc/php/conf.d/glpi.ini "${PHP_INI_DIR}/conf.d/000-glpi.ini"
COPY ./llsolutions/docker/files/opt/glpi/ /opt/glpi/
RUN find /opt/glpi -type f -iname "*.sh" -exec sed -i 's/\r$//' {} \; -exec chmod +x {} \; \
  && a2enconf zzz-glpi.conf

# L&L Solutions PHP overrides (loaded after 000-glpi.ini)
COPY ./llsolutions/php/custom-config.ini "${PHP_INI_DIR}/conf.d/custom-config.ini"
COPY ./llsolutions/php/zzz-llsolutions-session.ini "${PHP_INI_DIR}/conf.d/zzz-llsolutions-session.ini"

# Built GLPI application
COPY --from=builder --chown=www-data:www-data /usr/src/glpi /var/www/glpi

# L&L Solutions static assets (logos, CSS, JS) and Twig template overrides
COPY --chown=www-data:www-data ./llsolutions/assets/pics/ /var/www/glpi/public/pics/
COPY --chown=www-data:www-data ./llsolutions/assets/css/ /var/www/glpi/public/css/
COPY --chown=www-data:www-data ./llsolutions/assets/js/ /var/www/glpi/public/js/
COPY --chown=www-data:www-data ./llsolutions/overrides/templates/ /var/www/glpi/templates/

# Optional build-time branding override (defaults to HML values in head.html.twig)
ARG LL_BRAND=""
ARG LL_PUBLIC_URL=""
RUN H=/var/www/glpi/templates/layout/parts/head.html.twig; \
    if [ -n "${LL_BRAND}" ]; then \
      B=$(printf '%s' "${LL_BRAND}" | sed 's/[&#\\]/\\&/g'); \
      sed -i "s#L&L Solutions | Suporte HML#${B}#g" "$H"; \
    fi; \
    if [ -n "${LL_PUBLIC_URL}" ]; then \
      U=$(printf '%s' "${LL_PUBLIC_URL}" | sed 's/[&#\\]/\\&/g'); \
      sed -i "s#https://suporte-hml.llsolutions.com.br#${U}#g" "$H"; \
    fi

RUN mkdir -p /var/glpi && chown www-data:www-data /var/glpi
VOLUME /var/glpi

ARG GLPI_MARKETPLACE_DIR=/var/glpi/marketplace

ENV \
  GLPI_INSTALL_MODE=DOCKER \
  GLPI_CONFIG_DIR=/var/glpi/config \
  GLPI_MARKETPLACE_DIR=${GLPI_MARKETPLACE_DIR} \
  GLPI_VAR_DIR=/var/glpi/files \
  GLPI_LOG_DIR=/var/glpi/logs \
  GLPI_SKIP_AUTOINSTALL=false \
  GLPI_SKIP_AUTOUPDATE=false

EXPOSE 80

USER www-data

ENTRYPOINT ["/opt/glpi/entrypoint.sh"]
CMD ["/usr/bin/supervisord", "-c", "/etc/supervisor/supervisord.conf"]

WORKDIR /var/www/glpi
