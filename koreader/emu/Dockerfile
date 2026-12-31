# KOReader for desktop Linux, to look at the plugin without a reader: tools in koreader/emu/shots.sh.
FROM debian:bookworm-slim
ARG KO=v2026.07.1
ARG ARCH=arm64
RUN apt-get update && apt-get install -y --no-install-recommends libsdl2-2.0-0 curl ca-certificates xz-utils && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL "https://github.com/koreader/koreader/releases/download/$KO/koreader-linux-$ARCH-$KO.tar.xz" -o /tmp/ko.tar.xz \
 && mkdir -p /opt && tar -xJf /tmp/ko.tar.xz -C /opt && rm /tmp/ko.tar.xz && ls /opt
