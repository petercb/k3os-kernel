#!/bin/bash
# Download the Siderolabs reference kernel configs at a given git ref.
#
# Usage: scripts/fetch-reference-configs.sh <git-ref>
#   <git-ref>  any ref in github.com/siderolabs/pkgs, e.g. main, v1.15.0, a1b2c3d
#
# Siderolabs tags use Talos version numbers, not Linux kernel versions, so the
# ref is always supplied by the caller and never stored in the repository.
# Outputs: tmp/ref-config-amd64 and tmp/ref-config-arm64
set -euo pipefail

if [ "$#" -ne 1 ] || [ -z "$1" ]
then
    echo "Usage: $0 <git-ref>" >&2
    exit 2
fi

ref="$1"
base_url="https://raw.githubusercontent.com/siderolabs/pkgs/${ref}/kernel/build"
out_dir="$(cd "$(dirname "$0")/.." && pwd)/tmp"
mkdir -p "${out_dir}"

# Download both before publishing either, so a failure leaves no partial result
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

for arch in amd64 arm64
do
    url="${base_url}/config-${arch}"
    echo "Fetching ${url}"
    curl --fail --silent --show-error --location "${url}" --output "${work}/config-${arch}"
done

for arch in amd64 arm64
do
    mv "${work}/config-${arch}" "${out_dir}/ref-config-${arch}"
    echo "${out_dir}/ref-config-${arch}: $(grep -m1 'Kernel Configuration' "${out_dir}/ref-config-${arch}" || echo 'no kernel version header found')"
done
