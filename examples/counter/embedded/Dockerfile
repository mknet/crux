# Embedded Rust Build-Container (NUCLEO-F303RE / Crux counter)
FROM rust:1-bookworm

RUN apt-get update && apt-get install -y \
    gcc-arm-none-eabi \
    && rm -rf /var/lib/apt/lists/*

RUN rustup target add thumbv7em-none-eabihf

WORKDIR /repo
