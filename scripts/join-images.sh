#!/usr/bin/env bash
# Joins the images of both architectures into one tag, and never replaces a tag.
#
# Usage: join-images.sh <image>:<tag> <image>:<build>-<arch>...
#
# A published tag keeps its images for good, so that a test of today can be
# repeated later. When the tag is there already with exactly these images, a
# run that broke off is being repeated, and there is nothing to do. With other
# images the script fails and changes nothing: take another tag.
# A registry that does not answer is not a tag that is free. The tag is read
# again afterwards, so that another writer at the same moment is noticed; the
# concurrency group of the workflow keeps others away, so the script runs in one only.
set -euo pipefail

[[ $# -ge 2 ]] || { echo "usage: join-images.sh <image>:<tag> <image>:<build>-<arch>..." >&2; exit 2; }
[[ "${GITHUB_ACTIONS:-}" == true ]] || { echo "FAIL only the workflows publish, one run at a time: a registry cannot refuse a second writer" >&2; exit 1; }
retry="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/retry.sh"
tag=$1
shift

parts() {  # the images behind a reference, those of an index or a single one: platform and digest
    local raw
    raw=$("${retry}" docker buildx imagetools inspect --raw "$1") || return 1
    if jq -e 'has("manifests")' >/dev/null <<<"${raw}"; then
        jq -r '.manifests[] | "\(.platform.os)/\(.platform.architecture) \(.digest)"' <<<"${raw}"
    else
        "${retry}" docker buildx imagetools inspect --format '{{.Image.OS}}/{{.Image.Architecture}} {{.Manifest.Digest}}' "$1" || return 1
        echo  # docker prints no newline after it
    fi
}

want=$(for image in "$@"; do parts "${image}" || exit 1; done | sort)
errors=$(mktemp)
trap 'rm -f "${errors}"' EXIT
if have=$(parts "${tag}" 2>"${errors}"); then
    if [[ "$(sort <<<"${have}")" == "${want}" ]]; then
        echo "ok   ${tag} has these images already"
        exit 0
    fi
    echo "FAIL ${tag} is published with other images, and a published tag is not replaced" >&2
    exit 1
elif [[ "$(grep '^ERROR: ' "${errors}" | tail -n 1)" != "ERROR: ${tag}: not found" ]]; then  # a token service can say "not found" too
    cat "${errors}" >&2
    echo "FAIL ${tag}: whether it is there is not known" >&2
    exit 1
fi
"${retry}" docker buildx imagetools create --tag "${tag}" "$@"
have=$(parts "${tag}")
[[ "$(sort <<<"${have}")" == "${want}" ]] || { echo "FAIL ${tag} has other images than those just joined: somebody else wrote it too" >&2; exit 1; }
