#!/bin/bash
# Update the kernel parameters in .circleci/config.yml, the single source of
# truth for the kernel version and Ubuntu build.
#
# Usage: scripts/upgrade-kernel.sh <kernel_version> <ubuntu_build> <ubuntu_name> <abi_version>
#   kernel_version  e.g. 7.3.0
#   ubuntu_build    e.g. 18
#   ubuntu_name     Ubuntu release codename, e.g. resolute
#   abi_version     e.g. 18
#
# ubuntu_flavour is not a parameter: it stays "generic" across kernel versions.
# The Ubuntu kernel tag Ubuntu-<kernel_version>-<ubuntu_build>.<abi_version>
# must exist before anything is written.
set -euo pipefail

if [ "$#" -ne 4 ]
then
    echo "Usage: $0 <kernel_version> <ubuntu_build> <ubuntu_name> <abi_version>" >&2
    exit 2
fi

kernel_version="$1"
ubuntu_build="$2"
ubuntu_name="$3"
abi_version="$4"

[[ "${kernel_version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Invalid kernel_version: ${kernel_version}" >&2; exit 2; }
[[ "${ubuntu_build}" =~ ^[0-9]+$ ]] || { echo "Invalid ubuntu_build: ${ubuntu_build}" >&2; exit 2; }
[[ "${ubuntu_name}" =~ ^[a-z]+$ ]] || { echo "Invalid ubuntu_name: ${ubuntu_name}" >&2; exit 2; }
[[ "${abi_version}" =~ ^[0-9]+$ ]] || { echo "Invalid abi_version: ${abi_version}" >&2; exit 2; }

config="$(cd "$(dirname "$0")/.." && pwd)/.circleci/config.yml"
tag="Ubuntu-${kernel_version}-${ubuntu_build}.${abi_version}"
repo="https://git.launchpad.net/~ubuntu-kernel/ubuntu/+source/linux/+git/${ubuntu_name}"

echo "Checking for tag ${tag} in ${repo}"
if ! git ls-remote --exit-code --tags "${repo}" "refs/tags/${tag}" > /dev/null
then
    echo "Tag ${tag} not found; ${config} not modified" >&2
    exit 1
fi

get_param() {
    yq ".parameters.$1.default" "${config}"
}

# Targeted edit: `yq -i` would reformat the whole file.
set_param() {
    local tmp
    tmp="$(mktemp)"
    awk -v key="$1" -v val="$2" '
        /^[^ #]/ { in_params = ($0 ~ /^parameters:/) }
        in_params && index($0, "  " key ":") == 1 { found = 1 }
        found && /^    default:/ { print "    default: \"" val "\""; found = 0; next }
        { print }
    ' "${config}" > "${tmp}"
    cat "${tmp}" > "${config}"
    rm -f "${tmp}"
    [ "$(get_param "$1")" = "$2" ] || { echo "Failed to set $1 to $2" >&2; exit 1; }
}

update_param() {
    local old
    old="$(get_param "$1")"
    set_param "$1" "$2"
    echo "$1: ${old} -> $2"
}

update_param kernel_version "${kernel_version}"
update_param ubuntu_build "${ubuntu_build}"
update_param ubuntu_name "${ubuntu_name}"
update_param abi_version "${abi_version}"

echo
echo "Updated ${config}."
echo "Next: scripts/fetch-reference-configs.sh <siderolabs-ref> to get matching reference configs."
