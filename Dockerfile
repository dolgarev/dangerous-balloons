FROM debian:12-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        gnat \
        gprbuild \
        libncursesada11-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
