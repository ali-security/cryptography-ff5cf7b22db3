#!/bin/bash
# seal: apply the OpenSSL CVE backports vendored in seal-openssl/ (if any) to
# the pristine OpenSSL 3.1.1 source tree in the current directory, in
# file-name order. 41.0.2's wheels statically link OpenSSL 3.1.1; every leg
# that builds that OpenSSL (wheel-builder.yml's sdist job, ci.yml's macOS and
# Windows legs) runs this between extracting the release tarball and
# Configure, so the OpenSSL they link is the one the sealed wheels ship.
#
# Usage: seal_apply_openssl_patches.sh <path to seal-openssl/>
set -euxo pipefail
export LC_ALL=C

# Windows passes backslash paths, which bash would read as glob escapes.
PATCH_DIR="${1//\\//}"

# The seal-openssl/ patches arrive with the CVE patches. The unpatched base
# build (version patch only) has no seal-openssl/ directory and compiles the
# pristine OpenSSL release, exactly as the public wheels bundle it.
if ! compgen -G "$PATCH_DIR/*.patch" >/dev/null; then
    echo "seal: no seal-openssl patches in $PATCH_DIR (unpatched base build): building pristine OpenSSL 3.1.1"
    exit 0
fi

# Inside a git work tree `git apply` only patches paths below the current
# directory and silently skips the rest, so the tree must stand alone.
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "$(pwd) is inside a git work tree; extract OpenSSL outside it" >&2
    exit 1
fi
test -f VERSION.dat

for p in "$PATCH_DIR"/*.patch; do
    echo "applying $(basename "$p")"
    # A Windows checkout with core.autocrlf=true turns the patch into CRLF,
    # which no longer matches the LF OpenSSL sources; strip the CRs, and keep
    # git from rewriting the patched files with CRLF on the way out.
    tr -d '\r' < "$p" | git -c core.autocrlf=false apply --verbose -
done
