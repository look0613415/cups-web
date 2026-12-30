FROM debian:stable-slim

ARG TARGETARCH
ARG TARGETVARIANT

LABEL maintainer="涵曦 <im.hanxi@gmail.com>"
LABEL description="Debian-based CUPS server with Epson L380 official driver preinstalled"

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Asia/Shanghai
ENV CUPSADMIN=print
ENV CUPSPASSWORD=print

# Install packages directly for the current architecture (do not pre-check availability)
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
      wget \
      curl \
      gnupg2 \
      ca-certificates \
      libcups2 \
      libcupsimage2 \
      cups \
      cups-client \
      cups-filters \
      libjpeg62-turbo \
      libpng16-16 \
      libtiff6 \
      libusb-1.0-0 \
      lsb-release \
      apt-utils \
      usbutils \
      printer-driver-gutenprint \
      printer-driver-all \
      printer-driver-cups-pdf \
      printer-driver-foo2zjs \
      foomatic-db-compressed-ppds \
      openprinting-ppds \
      hpijs-ppds \
      hp-ppd \
      hplip \
      avahi-daemon && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# Optional: Epson proprietary driver (epson-inkjet-printer-201601w / epson-printer-utility).
# These packages are governed by the Epson EULA, which does not permit redistribution, so this
# step is DISABLED by default. Enabling it makes the built image (and anything you push to a
# registry) a redistribution of Epson proprietary binaries — that is your responsibility.
# For the permissively licensed ESC/P-R driver use ../drivers/ instead.
ARG INSTALL_EPSON_PROPRIETARY_DRIVER=0
RUN if [ "${INSTALL_EPSON_PROPRIETARY_DRIVER}" = "1" ]; then \
    mkdir -p /tmp/epson_driver && \
    wget -q -O /tmp/epson_driver/epson-inkjet-printer-201601w_1.0.1-1_amd64.deb \
    https://download-center.epson.com.cn/f/module/81976474-cb4d-4b75-a0d8-ebc9ebde70d0/epson-inkjet-printer-201601w_1.0.1-1_amd64.deb && \
    wget -q -O /tmp/epson_driver/epson-printer-utility_1.2.2-1_amd64.deb \
    https://download-center.epson.com.cn/f/module/b04dc5b0-cb78-4ce7-98c8-06731fb74062/epson-printer-utility_1.2.2-1_amd64.deb && \
    dpkg -i /tmp/epson_driver/*.deb || apt-get install -y -f --no-install-recommends; \
    rm -rf /tmp/epson_driver; \
  fi && rm -rf /var/lib/apt/lists/*

RUN sed -i 's/Listen localhost:631/Listen 0.0.0.0:631/' /etc/cups/cupsd.conf && \
    sed -i 's/Browsing Off/Browsing On/' /etc/cups/cupsd.conf && \
    sed -i 's/<Location \/>/<Location \/>\n  Allow All/' /etc/cups/cupsd.conf && \
    sed -i 's/<Location \/admin>/<Location \/admin>\n  Allow All\n  Require user @SYSTEM/' /etc/cups/cupsd.conf && \
    sed -i 's/<Location \/admin\/conf>/<Location \/admin\/conf>\n  Allow All/' /etc/cups/cupsd.conf && \
    echo "ServerAlias *" >> /etc/cups/cupsd.conf && \
    echo "DefaultEncryption Never" >> /etc/cups/cupsd.conf
RUN cp -rp /etc/cups /etc/cups-bak
VOLUME [ "/etc/cups" ]

EXPOSE 631

COPY entrypoint.sh /
RUN chmod +x /entrypoint.sh

CMD ["/entrypoint.sh"]
