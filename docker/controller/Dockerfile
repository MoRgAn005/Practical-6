FROM debian:12-slim
RUN apt-get update && apt-get install -y --no-install-recommends \
    ansible-core openssh-client ca-certificates \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /work
