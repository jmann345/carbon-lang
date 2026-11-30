# Part of the Carbon Language project, under the Apache License v2.0 with LLVM
# Exceptions. See /LICENSE for license information.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# Pre-baked Ubuntu 22.04 + LLVM 21.1.8 + Bazelisk + uv builder image for
# Google Cloud Build CI. Installs LLVM at /home/runner/llvm so detected tool
# paths match upstream's github-action-ubuntu-22.04 Bazel remote cache key.

FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive
ENV LLVM_RELEASE=21.1.8
ENV BAZELISK_VERSION=v1.25.0
ENV UV_VERSION=0.11.15
ENV NODE_VERSION=20.19.0
ENV LLVM_PATH=/home/runner/llvm

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    git \
    gnupg \
    libncurses5 \
    libtinfo5 \
    pkg-config \
    python3 \
    python3-pip \
    python3-venv \
    wget \
    xz-utils \
    zlib1g-dev \
  && rm -rf /var/lib/apt/lists/*

# Install Node.js 20 LTS (needed by prettier@3.3.3 in prek).
RUN curl -fsSL "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-x64.tar.xz" \
  | tar -xJ --strip-components=1 -C /usr/local \
  && node --version && npm --version

# Install Bazelisk.
RUN curl -fsSL -o /usr/local/bin/bazelisk \
    "https://github.com/bazelbuild/bazelisk/releases/download/${BAZELISK_VERSION}/bazelisk-linux-amd64" \
  && chmod +x /usr/local/bin/bazelisk \
  && bazelisk --version

# Install uv (matching upstream build-setup-common version).
RUN curl -fsSL "https://github.com/astral-sh/uv/releases/download/${UV_VERSION}/uv-x86_64-unknown-linux-gnu.tar.gz" \
  | tar -xz --strip-components=1 -C /usr/local/bin \
  && uv --version

# Install LLVM/Clang 21.1.8 into /home/runner/llvm and prune unused artifacts,
# mirroring .github/actions/build-setup-ubuntu/action.yml.
RUN mkdir -p "${LLVM_PATH}" \
  && wget --show-progress=off -O /tmp/llvm.tar.xz \
    "https://github.com/llvm/llvm-project/releases/download/llvmorg-${LLVM_RELEASE}/LLVM-${LLVM_RELEASE}-Linux-X64.tar.xz" \
  && tar -xJf /tmp/llvm.tar.xz --strip-components=1 -C "${LLVM_PATH}" \
  && rm -f /tmp/llvm.tar.xz \
  && rm -f "${LLVM_PATH}"/lib/*.a "${LLVM_PATH}"/lib/*.so "${LLVM_PATH}"/lib/*.so.* \
  && rm -f "${LLVM_PATH}"/bin/flang-* "${LLVM_PATH}"/bin/mlir-* \
    "${LLVM_PATH}"/bin/clang-scan-deps "${LLVM_PATH}"/bin/clang-check \
    "${LLVM_PATH}"/bin/clang-repl "${LLVM_PATH}"/bin/*-test \
    "${LLVM_PATH}"/bin/llvm-lto* "${LLVM_PATH}"/bin/llvm-reduce \
    "${LLVM_PATH}"/bin/llvm-bolt* "${LLVM_PATH}"/bin/llvm-exegesis \
    "${LLVM_PATH}"/bin/llvm-jitlink "${LLVM_PATH}"/bin/bugpoint \
    "${LLVM_PATH}"/bin/opt "${LLVM_PATH}"/bin/llc \
  && "${LLVM_PATH}/bin/clang++" --version

ENV PATH="${LLVM_PATH}/bin:/usr/local/bin:/usr/bin:/bin"
