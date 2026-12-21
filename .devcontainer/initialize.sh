#!/bin/bash
# Runs on the host before the devcontainer starts (initializeCommand).
# Builds the Dockerfile `configmod` target for the host architecture, with the
# kernel build parameters taken from .circleci/config.yml (via envvars), and
# tags it as the image devcontainer.json refers to.
set -euo pipefail

cd "$(dirname "$0")/.."

# shellcheck source=envvars
source ./envvars

export DOCKER_BUILDKIT=1

echo "Building devcontainer image for kernel ${KERNEL_VERSION}-${UBUNTU_BUILD}.${ABI_VERSION} (${UBUNTU_NAME}, ${TARGETARCH})"
docker build \
    --platform "linux/${TARGETARCH}" \
    --tag "k3os-kernel-configmod:devcontainer" \
    --cache-from "${IMAGE_FQN}:${IMAGE_TAG},${IMAGE_FQN}-configmod:${IMAGE_TAG}" \
    --build-arg "KERNEL_VERSION=${KERNEL_VERSION}" \
    --build-arg "UBUNTU_BUILD=${UBUNTU_BUILD}" \
    --build-arg "UBUNTU_FLAVOUR=${UBUNTU_FLAVOUR}" \
    --build-arg "UBUNTU_NAME=${UBUNTU_NAME}" \
    --build-arg "ABI_VERSION=${ABI_VERSION}" \
    --target=configmod \
    .
