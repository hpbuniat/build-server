# create a container as "deploy" replacement
# it's a container to build the web app without changing the host
# "containerize all the things"

FROM inviaflights/wheezy-apache-php:latest
LABEL authors="Tibor Sári <tiborsari@gmx.de>, Hans-Peter Buniat <hpbuniat@googlemail.com>"

# php
ENV DEBIAN_FRONTEND noninteractive
ENV NODE_VERSION 8.17.0
ENV NPM_VERSION 6.14.17
ENV COMPOSER_VERSION 2.2.29

# wheezy is no longer provided by deb.debian.org, replaced with archive.debian.org
RUN printf 'deb http://archive.debian.org/debian wheezy main contrib non-free\ndeb http://archive.debian.org/debian-security/ wheezy/updates main contrib non-free\n' > /etc/apt/sources.list \
    && echo "deb http://archive.debian.org/debian wheezy-backports main contrib non-free" >> /etc/apt/sources.list.d/backports.list

RUN \
    apt-get update -o Acquire::Check-Valid-Until=false -qqy && \
    apt-get upgrade -o Acquire::Check-Valid-Until=false -qqy && \
    apt-get install -o Acquire::Check-Valid-Until=false --no-install-recommends -qqy --force-yes \
        apt-transport-https \
        apt-utils \
        autoconf \
        automake \
        bzip2 \
        ca-certificates \
        file \
        g++ \
        gcc \
        git \
        libbz2-dev \
        libc6-dev \
        libevent-dev \
        libffi-dev \
        libgeoip-dev \
        libglib2.0-dev \
        liblzma-dev \
        libmysqlclient-dev \
        libncurses-dev \
        libpq-dev \
        libreadline-dev \
        libsqlite3-dev \
        libssl-dev \
        libtool \
        libxml2-dev \
        libxslt-dev \
        libyaml-dev \
        make \
        mysql-client \
        patch \
        xz-utils \
        openssh-client \
        rsync \
        subversion \
        sudo \
        unzip \
        zlib1g-dev \
    && \
    apt-get install -o Acquire::Check-Valid-Until=false --no-install-recommends -qqy --force-yes \
        gifsicle \
        imagemagick \
        libjpeg-dev \
        libjpeg-progs \
        libpng-dev \
        libwebp-dev \
        libmagickcore-dev \
        libmagickcore5-extra \
        optipng \
        webp \
    && \
    apt-get -t wheezy-backports install -o Acquire::Check-Valid-Until=false --no-install-recommends -qqy --force-yes \
        git \
        ca-certificates
RUN \
    apt-get install -y --force-yes \
        ca-certificates \
        #libcurl4-openssl-dev \
        #libldap-2.4-2=2.4.31+really2.4.40+dfsg-1+deb8u1~bpo70+1 \
        #libldap2-dev \
        #libgnutls-deb0-28 \
    && update-ca-certificates --fresh \
    && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

RUN set -ex \
      && for GPG_KEYS in \
	4ED778F539E3634C779C87C6D7062848A1AB005C \
	94AE36675C464D64BAFA68DD7434390BDBE9B9C5 \
	74F12602B6F1C4E913FAA37AD3A89613643B6201 \
	71DCFD284A79C3B38668286BC97EC7A07EDE3FC1 \
	8FCCA13FEF1D0C2E91008E09770F7A9A5AE15600 \
	C4F0DFFF4E8C1A8236409D08E73BC641CC11F4C8 \
	C82FA3AE1CBEDC6BE46B9360C43CEC45C17AB93C \
	DD8F2338BAE7501E3DD5AC78C273792F7D83545D \
	A48C2BEE680E841632CD4E44F07496B3EB3C1762 \
	108F52B48DB57BB0CC439B2997B01419BD92F80A \
	B9E2F5981AA6E0CD28160D9FF13993A75599653C \
	9554F04D7259F04124DE6B476D5A82AC7E37093B \
	B9AE9905FFD7803F25714661B63B535A4C206CA9 \
	77984A986EBC2AA786BC0F66B01FBB92821C587A \
	93C7E9E91B49E432C2F75674B0A78B0A6C481CF6 \
	56730D5401028683275BD23C23EFEFE93C4CFFFE \
	FD3A5288F042B6850C66B31F09FE44734EB7990E \
	114F43EE0176B71C7BC219DD50A3051F888C628D \
	7937DFD2AB06298B2293C3187D33FF9D0246406D \
      ; do \
	    gpg --keyserver keyserver.ubuntu.com --recv-keys "$GPG_KEYS"; \
      done

# install specified composer, node, npm node-gyp and yarn
# && fix broken npm installation after npm installation (missing /usr/local/lib/node_modules/npm/node_modules) ...
RUN rm -rf /usr/local/bin/npm \
    && rm -rf /usr/local/lib/node_modules \
    && rm -rf ~/.npm \
    && curl -sS --insecure -o /etc/ssl/certs/curl-cacert.pem "https://curl.se/ca/cacert.pem" \
    && update-ca-certificates \
  && curl -sSLO "https://nodejs.org/dist/v$NODE_VERSION/node-v$NODE_VERSION-linux-x64.tar.gz" \
  && curl -sSLO "https://nodejs.org/dist/v$NODE_VERSION/SHASUMS256.txt.asc" \
    && gpg --verify SHASUMS256.txt.asc \
  && grep " node-v$NODE_VERSION-linux-x64.tar.gz\$" SHASUMS256.txt.asc | sha256sum -c - \
    && tar -xzf "node-v$NODE_VERSION-linux-x64.tar.gz" -C /usr/local --strip-components=1 \
    && rm "node-v$NODE_VERSION-linux-x64.tar.gz" SHASUMS256.txt.asc \
  && curl -skSLO https://classic.yarnpkg.com/latest.tar.gz \
    && tar -xzf latest.tar.gz -C /usr/local --strip-components=1 \
    && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/* \
  && npm install -g bower node-gyp npm@$NPM_VERSION \
#  && cd /usr/local/lib/node_modules/npm \
#    && yarn install \
  && curl -sS --insecure -o /usr/local/bin/composer https://getcomposer.org/download/$COMPOSER_VERSION/composer.phar \
    && chmod +x /usr/local/bin/composer

# copy build script
ADD build.sh /usr/local/bin/build-application
RUN chmod +x /usr/local/bin/build-application

ADD entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# Set up the application directory
VOLUME ["/app"]
WORKDIR /app

# Set up the command arguments
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD build-application