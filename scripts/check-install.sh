#!/bin/sh
# Checks that the package in dist/ for each of the given systems, named as
# Docker images, could be installed there. Nothing is installed: the system's
# package manager only works out whether it could install the package together
# with everything it depends on.
#
#   scripts/check-install.sh debian:stable ubuntu:latest
#   scripts/check-install.sh fedora:latest opensuse/tumbleweed
set -eu

cd "$(dirname "$0")/.."

for image in "$@"; do
    echo "=== $image"
    case "$image" in
        debian:* | ubuntu:*)
            # The package named after this system: win31de_1.03_debian13_amd64.deb.
            docker run --rm -v "$PWD/dist:/dist:ro" "$image" sh -c '
                system=$(. /etc/os-release; printf "%s%s" "$ID" "${VERSION_ID:-}")
                apt-get -qq update && apt-get install --simulate /dist/*_"$system"_*.deb'
            ;;
        fedora:*)
            # dnf has no dry run. Declining the transaction it proposes ends in
            # "Operation aborted", which it only reaches once everything resolved.
            log=$(docker run --rm -v "$PWD/dist:/dist:ro" "$image" \
                sh -c 'dnf install --assumeno /dist/*.fc*.rpm' 2>&1) || true
            printf '%s\n' "$log"
            printf '%s\n' "$log" | grep -q 'Operation aborted'
            ;;
        opensuse/*)
            docker run --rm -v "$PWD/dist:/dist:ro" "$image" \
                sh -c 'zypper --non-interactive install --dry-run --allow-unsigned-rpm /dist/*.opensuse.*.rpm'
            ;;
        *)
            echo "do not know how to check $image" >&2
            exit 2
            ;;
    esac
done
