#!/bin/bash -e

##
# Pre-requirements:
# - env FUZZER: fuzzer name (from fuzzers/)
# - env TARGET: target name (from targets/)
# + env MAGMA: path to magma root (default: ../../)
# + env ISAN: if set, build the benchmark with ISAN/fatal canaries (default:
#       unset)
# + env HARDEN: if set, build the benchmark with hardened canaries (default:
#       unset)
# + env TARGET_VERSION: version in targets/<t>/releases to build (e.g. PIONEER);
#       unset builds the commit in the target's fetch.sh (default: unset)
#       non-default versions are appended as an image tag
##

if [ -z $FUZZER ] || [ -z $TARGET ]; then
    echo '$FUZZER and $TARGET must be specified as environment variables.'
    exit 1
fi
IMG_NAME="${IMAGE_PREFIX:-magma}/$FUZZER/$TARGET"
if [[ -n ${TARGET_VERSION:-} && $TARGET_VERSION != PIONEER ]]; then
    IMG_NAME="$IMG_NAME:$TARGET_VERSION"
fi
MAGMA=${MAGMA:-"$(cd "$(dirname "${BASH_SOURCE[0]}")/../../" >/dev/null 2>&1 \
    && pwd)"}
source "$MAGMA/tools/captain/common.sh"

CANARY_MODE=${CANARY_MODE:-1}

case $CANARY_MODE in
1)
    mode_flag="--build-arg canaries=1"
    ;;
2)
    mode_flag=""
    ;;
3)
    mode_flag="--build-arg fixes=1"
    ;;
esac

if [ ! -z $ISAN ]; then
    isan_flag="--build-arg isan=1"
fi
if [ ! -z $HARDEN ]; then
    harden_flag="--build-arg harden=1"
fi
if [ ! -z $SOURCE_COVERAGE ]; then
    coverage_flag="--build-arg source_coverage=1"
fi

set -x
docker build -t "$IMG_NAME" \
    --build-arg fuzzer_name="$FUZZER" \
    --build-arg target_name="$TARGET" \
    --build-arg target_version="${TARGET_VERSION:-}" \
    --build-arg USER_ID=$(id -u $USER) \
    --build-arg GROUP_ID=$(id -g $USER) \
    --build-arg max_jobs="${MAX_JOBS:-}" \
    $mode_flag $isan_flag $harden_flag $coverage_flag \
    -f "$MAGMA/docker/Dockerfile" "$MAGMA"
set +x

echo "$IMG_NAME"
