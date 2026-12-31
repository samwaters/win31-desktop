#!/bin/sh
# Builds dist/win31de_<version>_<system>_<architecture>.deb on a Debian or
# Ubuntu system, for that system.
#
#   scripts/build-deb.sh [--deps] [version]
#
# The version comes from the argument (a leading "v" is dropped), or else from
# the latest "v*" git tag, or else from CMakeLists.txt.
#
# --deps first installs what the build needs with apt-get, so it must then run
# as root. It is meant for a throwaway container; on your own system, run
# "sudo apt build-dep ./" once instead.
#
# The desktop uses a private part of Qt, so a package only installs on the
# release it was built on (the one named in the file), and has to be rebuilt
# when that release's Qt changes.
set -eu

cd "$(dirname "$0")/.."
. scripts/packaging-common.sh
read_arguments "$@"

if [ "$install_deps" = yes ]; then
    export DEBIAN_FRONTEND=noninteractive
    apt-get -qq update
    apt-get -y -qq install --no-install-recommends build-essential
    apt-get -y -qq build-dep ./
fi

if ! command -v dpkg-buildpackage > /dev/null; then
    echo "dpkg-buildpackage not found: this needs a Debian or Ubuntu system (or container)" >&2
    exit 1
fi

# The changelog is where the Debian tools read the version from.
maintainer=$(sed -n 's/^Maintainer: //p' debian/control)
cat > debian/changelog <<END
$package ($version) unstable; urgency=medium

  * Version $version. See CHANGELOG.md.

 -- $maintainer  $(date -R)
END

# No separate package of debugging symbols, and no signing.
DEB_BUILD_OPTIONS=noautodbgsym dpkg-buildpackage --build=binary --no-sign

# dpkg-buildpackage leaves its results beside the project folder. The file is
# renamed after the system it is for: debian13, ubuntu26.04 and so on.
system=$(. /etc/os-release; printf '%s%s' "$ID" "${VERSION_ID:-}")
architecture=$(dpkg --print-architecture)
mkdir -p dist
rm -f dist/${package}_*_${system}_*.deb
mv ../${package}_${version}_${architecture}.deb dist/${package}_${version}_${system}_${architecture}.deb
rm -f ../${package}_${version}_*.buildinfo ../${package}_${version}_*.changes

deb=dist/${package}_${version}_${system}_${architecture}.deb
dpkg-deb --info "$deb"
dpkg-deb --contents "$deb"
