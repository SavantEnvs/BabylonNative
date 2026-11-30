# syntax=docker/dockerfile:1.7
#
# Commit image for BabylonNative (savantenvs). Builds on the org base image.
#   DOCKER_BUILDKIT=1 docker build -f mayhem/Dockerfile --build-arg COMMIT=$(git rev-parse HEAD) -t tag .
FROM ghcr.io/savantenvs/base:20261023

ARG COMMIT
ARG REPO_URL
ARG SOURCE_DATE_EPOCH
ARG SANITIZER_FLAGS
ARG COVERAGE_FLAGS=
ARG MAYHEM_JOBS=

# Build tools + the system libraries bgfx's CMake requires on Linux (X11, OpenGL/EGL, curl for UrlLib).
USER root
RUN [ -n "$SOURCE_DATE_EPOCH" ] && repro-sources-list.sh || true ; \
    apt-get update && apt-get install -yq --no-install-recommends \
        ca-certificates git cmake ninja-build pkg-config python3 \
        libgl-dev libegl-dev libgles-dev libx11-dev libwayland-dev libcurl4-openssl-dev \
    && rm -rf /var/lib/apt/lists/*

# Upstream's CMake fetches its dependencies with FetchContent at configure time. Pre-fetch each one
# at the exact commit pinned in upstream's CMakeLists.txt into /opt/toolchains/deps/<name>-<rev>/src
# (SPEC §6.2 item 19); build.sh points FETCHCONTENT_SOURCE_DIR_<NAME> at them and disconnects.
# They are built by upstream's CMake (with the project), so only sources are cached here.
RUN set -eux; fetch() { name=$1 url=$2 rev=$3; d=/opt/toolchains/deps/$name-$rev/src; \
        mkdir -p "$d"; git -C "$d" init -q; git -C "$d" remote add origin "$url"; \
        git -C "$d" fetch -q --depth 1 origin "$rev"; git -C "$d" checkout -q FETCH_HEAD; \
        test "$(git -C "$d" rev-parse HEAD)" = "$rev"; rm -rf "$d/.git"; }; \
    fetch arcana.cpp  https://github.com/microsoft/arcana.cpp.git fe41b17dedea47b5dead98f0271ca284e94ac6a8; \
    fetch base-n      https://github.com/azawadzki/base-n.git     7573e77c0b9b0e8a5fb63d96dbde212c921993b4; \
    fetch bx          https://github.com/bkaradzic/bx.git         6ab26b7382aff3314d9110aee32b28fabd63ccc0; \
    fetch bimg        https://github.com/bkaradzic/bimg.git       be5ba1e82a6176d57335c4b589beff5be8d1d4b9; \
    fetch bgfx        https://github.com/BabylonJS/bgfx.git       e9d12ca26bcdff32b60dd48e83ad4af224f4325d; \
    fetch glslang     https://github.com/BabylonJS/glslang.git    f02debc9c37c4026a5ae2f1229e7f08c7df767e4; \
    fetch SPIRV-Cross https://github.com/BabylonJS/SPIRV-Cross.git 2b078efc3ca2ca3f6ce0069339ac409c643b0136; \
    fetch quickjs-ng  https://github.com/quickjs-ng/quickjs.git   93d3f7df465027f487ed37e175a0bc3012fee79e; \
    fetch GSL         https://github.com/Microsoft/GSL.git        152d6eb989a1ecd23fe9c9cfb2fb8cfc7c0cd0c1; \
    fetch draco       https://github.com/google/draco.git         8786740086a9f4d83f44aa83badfbea4dce7a1b5; \
    fetch meshoptimizer https://github.com/zeux/meshoptimizer.git 4affad044571506a5724c9a6f15424f43e86f731; \
    chmod -R a+rX,a-w /opt/toolchains/deps

USER mayhem
WORKDIR /mayhem
COPY --chown=2000:2000 . /mayhem

RUN if [ -x /opt/mayhem/ccache/prefill ]; then /opt/mayhem/ccache/prefill bash mayhem/build.sh; \
    else bash mayhem/build.sh; fi

RUN if [ -f mayhem/test.sh ]; then bash mayhem/test.sh; else echo "no mayhem/test.sh"; fi

LABEL org.opencontainers.image.source="${REPO_URL}" \
      org.opencontainers.image.revision="${COMMIT}" \
      rlenv.tier="commit" \
      rlenv.source_date_epoch="${SOURCE_DATE_EPOCH}" \
      rlenv.user="mayhem"

USER mayhem
WORKDIR /mayhem
