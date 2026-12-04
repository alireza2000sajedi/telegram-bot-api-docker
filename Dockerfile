# Build the official Telegram Bot API server from source.
# The source is fetched at build time; set TELEGRAM_BOT_API_REF to pin a tag/branch.
ARG DEBIAN_IMAGE=debian:bookworm-slim
FROM ${DEBIAN_IMAGE} AS builder

ARG DEBIAN_FRONTEND=noninteractive
ARG TELEGRAM_BOT_API_REF=master

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    cmake \
    g++ \
    git \
    gperf \
    libssl-dev \
    make \
    zlib1g-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
RUN git clone --depth 1 --recursive --branch "${TELEGRAM_BOT_API_REF}" \
    https://github.com/tdlib/telegram-bot-api.git .

RUN cmake -S . -B build -DCMAKE_BUILD_TYPE=Release \
    && cmake --build build --target install --parallel 2

FROM ${DEBIAN_IMAGE} AS runtime

ARG DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    libssl3 \
    libstdc++6 \
    zlib1g \
    && rm -rf /var/lib/apt/lists/*

RUN useradd --system --uid 10001 --home-dir /var/lib/telegram-bot-api \
      --create-home --shell /usr/sbin/nologin telegram-api \
    && mkdir -p /var/lib/telegram-bot-api /tmp/telegram-bot-api \
    && chown -R telegram-api:telegram-api /var/lib/telegram-bot-api /tmp/telegram-bot-api

COPY --from=builder /usr/local/bin/telegram-bot-api /usr/local/bin/telegram-bot-api
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod 0755 /usr/local/bin/docker-entrypoint.sh

USER telegram-api
WORKDIR /var/lib/telegram-bot-api
VOLUME ["/var/lib/telegram-bot-api"]
EXPOSE 8081

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
