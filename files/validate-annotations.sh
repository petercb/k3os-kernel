#!/bin/bash
# Validate (and auto-correct) the kernel config annotations inside the configmod
# image. Runs `debian/rules <CONFIGMODE>configs` (default: update).
#
#   CONFIGMODE=update|edit  which configs target to run (default: update)
#   NONINTERACTIVE=1        answer every prompt with the default (empty line)
#
# The annotations file in the mounted workspace is copied into the kernel
# source tree before the run and written back afterwards (success or failure),
# so edits made in the workspace after the image was built are what gets
# validated, and the result always lands back in the workspace.
#
# Exit status is that of `debian/rules`, with one exception: check-config
# differences that are only compiler-dependent symbols (they come from the
# upstream annotations this file includes and vary with the build host's
# toolchain) are reported but do not fail the run. Output is not suppressed.

# Symbols whose value depends on the host toolchain rather than on annotations
COMPILER_SYMBOLS="CONFIG_(CC_CAN_LINK(_STATIC)?|CC_VERSION_TEXT|CC_HAS_MARCH_NATIVE|X86_NATIVE_CPU)"

# Run from the kernel source tree whatever the caller's working directory is
# (the devcontainer opens in /root/project)
cd "${KERNEL_WORK:-/usr/src/linux}" || exit 1

FLAVOUR="${KERNEL_FLAVOUR:-k3os}"
TREE_ANNOTATIONS="debian.${FLAVOUR}/config/annotations"
WORKSPACE_ANNOTATIONS="/root/project/overlay/debian.${FLAVOUR}/config/annotations"

if [ -f "${WORKSPACE_ANNOTATIONS}" ]
then
    cp "${WORKSPACE_ANNOTATIONS}" "${TREE_ANNOTATIONS}"
fi

debian/rules clean

log="$(mktemp)"
trap 'rm -f "${log}"' EXIT

if [ "${CONFIGMODE:-update}" = "edit" ]
then
    # The TUI needs a real TTY on stdout, so no capturing here
    rc=0
    debian/rules editconfigs || rc=$?
elif [ "${NONINTERACTIVE:-0}" = "1" ]
then
    # Redirect from a process substitution rather than piping into make, so the
    # exit status is debian/rules' and not that of `yes` dying from SIGPIPE.
    debian/rules "${CONFIGMODE:-update}configs" < <(yes "") 2>&1 | tee "${log}"
    rc="${PIPESTATUS[0]}"
else
    debian/rules "${CONFIGMODE:-update}configs" 2>&1 | tee "${log}"
    rc="${PIPESTATUS[0]}"
fi

if [ "${rc}" -ne 0 ] && grep -q "^ERROR: [0-9]* config-check failures detected" "${log}"
then
    unexpected="$(
        {
            grep "^check-config:" "${log}" | grep -Ev \
                -e "^check-config: (loading annotations from |all good)" \
                -e "^check-config: [0-9]+ config options? ha(ve|s) changed" \
                -e "^check-config: ${COMPILER_SYMBOLS} changed from "
            grep -E "^(ERROR|make(\[[0-9]+\])?: \*\*\*)" "${log}" | grep -Ev \
                -e "^ERROR: [0-9]+ config-check failures detected" \
                -e "^make: \*\*\* \[debian/rules.d/1-maintainer.mk:[0-9]+: updateconfigs\]"
        } || true
    )"
    if [ -z "${unexpected}" ]
    then
        echo "NOTE: ignoring compiler-dependent check-config changes (host toolchain, not annotations)"
        rc=0
    fi
fi

sed -i -E "/^${COMPILER_SYMBOLS}([^A-Za-z0-9_]|$)/d" "${TREE_ANNOTATIONS}"

if [ -d "$(dirname "${WORKSPACE_ANNOTATIONS}")" ]
then
    cp "${TREE_ANNOTATIONS}" "${WORKSPACE_ANNOTATIONS}"
fi

exit "${rc}"
