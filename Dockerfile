FROM debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=ar_SA.UTF-8 \
    LANGUAGE=ar:en \
    LC_ALL=ar_SA.UTF-8 \
    RDP_USER=szx \
    RDP_PORT=3389 \
    DISPLAY=:10

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl gnupg wget \
    locales tzdata \
    xrdp xorgxrdp ssl-cert dbus-x11 dbus \
    xfce4-session xfwm4 xfdesktop4 xfce4-panel xfce4-settings xfce4-appfinder xfce4-l10n \
    xfce4-terminal thunar thunar-archive-plugin file-roller \
    mousepad ristretto galculator xfce4-taskmanager \
    xfce4-clipman xfce4-screenshooter \
    geany mupdf mpv \
    arc-theme gtk2-engines-murrine gtk2-engines-pixbuf gnome-themes-extra \
    adwaita-icon-theme fonts-inter \
    sudo adduser \
    x11-xserver-utils x11-xkb-utils xauth \
    fonts-noto-core fonts-noto-color-emoji fonts-dejavu-core fonts-liberation \
    fonts-hosny-amiri fonts-kacst \
    openssh-client git nano vim-tiny less \
    zip unzip p7zip-full bash-completion \
    libnss3-tools \
    && sed -i 's/^# *\(ar_SA.UTF-8\)/\1/' /etc/locale.gen \
    && sed -i 's/^# *\(en_US.UTF-8\)/\1/' /etc/locale.gen \
    && locale-gen \
    && rm -rf /var/lib/apt/lists/*

# Chrome is installed on Railway's amd64 runtime. Chromium is a fallback on other architectures.
RUN install -d -m 0755 /etc/apt/keyrings \
    && if [ "$(dpkg --print-architecture)" = "amd64" ]; then \
         curl -fsSL https://dl.google.com/linux/linux_signing_key.pub \
           | gpg --dearmor -o /etc/apt/keyrings/google-chrome.gpg; \
         echo 'deb [arch=amd64 signed-by=/etc/apt/keyrings/google-chrome.gpg] https://dl.google.com/linux/chrome/deb/ stable main' \
           > /etc/apt/sources.list.d/google-chrome.list; \
       fi \
    && apt-get update \
    && if [ "$(dpkg --print-architecture)" = "amd64" ]; then \
         apt-get install -y --no-install-recommends google-chrome-stable; \
       else \
         apt-get install -y --no-install-recommends chromium; \
       fi \
    && apt-get install -y --no-install-recommends telegram-desktop \
    && rm -rf /var/lib/apt/lists/*

RUN useradd -m -u 1000 -s /bin/bash -G sudo desktop \
    && echo 'desktop ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/desktop \
    && chmod 0440 /etc/sudoers.d/desktop

COPY rootfs/ /

RUN chmod 0755 /usr/local/bin/start-rdp.sh /usr/local/bin/chrome /usr/local/bin/szx-tweaks /usr/local/bin/szx-info /etc/xrdp/startwm.sh \
    && chown -R desktop:desktop /home/desktop \
    && find /home/desktop/Desktop -type f -name '*.desktop' -exec chmod 0755 {} \; \
    && chmod 0755 /usr/share/applications/*.desktop \
    && gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null

EXPOSE 3389

ENTRYPOINT ["/usr/local/bin/start-rdp.sh"]
