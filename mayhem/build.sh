#!/usr/bin/env bash
# mayhem/build.sh — builds BabylonNative's shader-compiler / shader-cache fuzz harnesses (sanitized,
# libFuzzer + standalone reproducers) and a normal-flags ShaderTool for mayhem/test.sh.
# Air-gapped and re-runnable: every FetchContent dependency resolves from the pinned sources the
# Dockerfile cached under /opt/toolchains/deps, with FetchContent disconnected.
set -euo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH

: "${SANITIZER_FLAGS=-fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer}"
: "${DEBUG_FLAGS:=-g -gdwarf-3}"
: "${CC:=clang}" ; : "${CXX:=clang++}" ; : "${LIB_FUZZING_ENGINE:=-fsanitize=fuzzer}"
: "${MAYHEM_JOBS:=$(nproc)}"
: "${COVERAGE_FLAGS=}"
: "${SRC:=/mayhem}"
: "${STANDALONE_FUZZ_MAIN:=/opt/mayhem/StandaloneFuzzTargetMain.c}"
export CC CXX

cd "$SRC"
D=/opt/toolchains/deps
DEPS_ARGS=(
  -DFETCHCONTENT_FULLY_DISCONNECTED=ON
  -DFETCHCONTENT_SOURCE_DIR_ARCANA.CPP=$D/arcana.cpp-fe41b17dedea47b5dead98f0271ca284e94ac6a8/src
  -DFETCHCONTENT_SOURCE_DIR_BASE-N=$D/base-n-7573e77c0b9b0e8a5fb63d96dbde212c921993b4/src
  -DFETCHCONTENT_SOURCE_DIR_BX=$D/bx-6ab26b7382aff3314d9110aee32b28fabd63ccc0/src
  -DFETCHCONTENT_SOURCE_DIR_BIMG=$D/bimg-be5ba1e82a6176d57335c4b589beff5be8d1d4b9/src
  -DFETCHCONTENT_SOURCE_DIR_BGFX=$D/bgfx-e9d12ca26bcdff32b60dd48e83ad4af224f4325d/src
  -DFETCHCONTENT_SOURCE_DIR_GLSLANG=$D/glslang-f02debc9c37c4026a5ae2f1229e7f08c7df767e4/src
  -DFETCHCONTENT_SOURCE_DIR_SPIRV-CROSS=$D/SPIRV-Cross-2b078efc3ca2ca3f6ce0069339ac409c643b0136/src
  -DFETCHCONTENT_SOURCE_DIR_QUICKJS-NG=$D/quickjs-ng-93d3f7df465027f487ed37e175a0bc3012fee79e/src
  -DFETCHCONTENT_SOURCE_DIR_GSL=$D/GSL-152d6eb989a1ecd23fe9c9cfb2fb8cfc7c0cd0c1/src
  -DFETCHCONTENT_SOURCE_DIR_DRACO=$D/draco-8786740086a9f4d83f44aa83badfbea4dce7a1b5/src
  -DFETCHCONTENT_SOURCE_DIR_MESHOPTIMIZER=$D/meshoptimizer-4affad044571506a5724c9a6f15424f43e86f731/src
)
# Linux/OpenGL configuration as upstream CI builds it; apps (npm) and device-only plugins off.
BN_ARGS=(
  -DBABYLON_NATIVE_BUILD_APPS=OFF -DBABYLON_NATIVE_INSTALL=OFF
  -DNAPI_JAVASCRIPT_ENGINE=QuickJS -DGRAPHICS_API=OpenGL -DOpenGL_GL_PREFERENCE=GLVND
  -DBABYLON_NATIVE_PLUGIN_NATIVEXR=OFF -DBABYLON_NATIVE_PLUGIN_NATIVECAMERA=OFF
  -DBABYLON_NATIVE_PLUGIN_NATIVEDRACO=ON -DBABYLON_NATIVE_PLUGIN_NATIVEMESHOPT=ON
)

# 1) Sanitized fuzz build: the whole project (glslang, SPIRV-Cross, ShaderCompiler, ShaderCache, ...)
#    is compiled with $SANITIZER_FLAGS + libFuzzer edge instrumentation, DWARF 3.
mkdir -p mayhem/build-fuzz
FLAGS="$SANITIZER_FLAGS $DEBUG_FLAGS"
case " $LIB_FUZZING_ENGINE " in *-fsanitize=fuzzer*) FLAGS="$FLAGS -fsanitize=fuzzer-no-link" ;; esac
$CC $SANITIZER_FLAGS $DEBUG_FLAGS -c "$STANDALONE_FUZZ_MAIN" -o mayhem/build-fuzz/standalone_main.o
$CXX $SANITIZER_FLAGS $DEBUG_FLAGS -c mayhem/lsan_off.cc -o mayhem/build-fuzz/lsan_off.o
cmake -G Ninja -S mayhem/fuzz -B mayhem/build-fuzz \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DCMAKE_C_FLAGS="$FLAGS" -DCMAKE_CXX_FLAGS="$FLAGS" \
  -DCMAKE_C_FLAGS_RELWITHDEBINFO="-O1 -DNDEBUG" -DCMAKE_CXX_FLAGS_RELWITHDEBINFO="-O1 -DNDEBUG" \
  -DBN_FUZZ_ENGINE="$LIB_FUZZING_ENGINE" \
  -DSTANDALONE_MAIN_OBJ="$SRC/mayhem/build-fuzz/standalone_main.o" \
  -DLSAN_OFF_OBJ="$SRC/mayhem/build-fuzz/lsan_off.o" \
  "${DEPS_ARGS[@]}" "${BN_ARGS[@]}"
TARGETS=(fuzz_shader_compile fuzz_shader_compute fuzz_shader_transform_feedback fuzz_shader_cache_load
         fuzz_canvas_path2d fuzz_canvas_color fuzz_draco_decode fuzz_meshopt_decode)
ALL=()
for t in "${TARGETS[@]}"; do ALL+=("$t" "$t-standalone"); done
cmake --build mayhem/build-fuzz -j"$MAYHEM_JOBS" --target "${ALL[@]}"
for t in "${ALL[@]}"; do cp -f "mayhem/build-fuzz/$t" "$SRC/$t"; done

# 2) Test build with the project's NORMAL flags: upstream's ShaderTool CLI (ShaderCompiler +
#    ShaderCache), which mayhem/test.sh drives.
cmake -G Ninja -S . -B mayhem/build-test -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_FLAGS="$COVERAGE_FLAGS" -DCMAKE_CXX_FLAGS="$COVERAGE_FLAGS" \
  "${DEPS_ARGS[@]}" "${BN_ARGS[@]}"
cmake --build mayhem/build-test -j"$MAYHEM_JOBS" --target ShaderTool
