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
# Exit status is that of `debian/rules`; its output is not suppressed.

FLAVOUR="${KERNEL_FLAVOUR:-k3os}"
TREE_ANNOTATIONS="debian.${FLAVOUR}/config/annotations"
WORKSPACE_ANNOTATIONS="/root/project/overlay/debian.${FLAVOUR}/config/annotations"

if [ -f "${WORKSPACE_ANNOTATIONS}" ]
then
    cp "${WORKSPACE_ANNOTATIONS}" "${TREE_ANNOTATIONS}"
fi

debian/rules clean

rc=0
if [ "${NONINTERACTIVE:-0}" = "1" ]
then
    # Redirect from a process substitution rather than piping, so the exit
    # status is debian/rules' and not that of `yes` dying from SIGPIPE.
    debian/rules "${CONFIGMODE:-update}configs" < <(yes "") || rc=$?
else
    debian/rules "${CONFIGMODE:-update}configs" || rc=$?
fi

sed -i \
    -e "/^CONFIG_CC_CAN_LINK/d" \
    -e "/^CONFIG_CC_VERSION_TEXT/d" \
    -e "/^CONFIG_CC_HAS_MARCH_NATIVE/d" \
    -e "/^CONFIG_X86_NATIVE_CPU/d" \
    "${TREE_ANNOTATIONS}"

if [ -d "$(dirname "${WORKSPACE_ANNOTATIONS}")" ]
then
    cp "${TREE_ANNOTATIONS}" "${WORKSPACE_ANNOTATIONS}"
fi

exit "${rc}"
