#!/usr/bin/env bash
# mayhem/test.sh — functional oracle: drives upstream's ShaderTool (ShaderCompiler + ShaderCache,
# built by mayhem/build.sh with normal flags) on known shaders and asserts the translated output:
# Babylon's attribute renaming, float->vec4 uniform retyping, transform-feedback compute rewriting,
# the cache entry count, and that invalid GLSL is rejected with glslang's diagnostic.
set -uo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH
: "${SRC:=/mayhem}"
cd "$SRC"

emit_ctrf() {
  local tool="$1" passed="$2" failed="$3" skipped="${4:-0}" pending="${5:-0}" other="${6:-0}"
  local tests=$(( passed + failed + skipped + pending + other ))
  cat > "${CTRF_REPORT:-$SRC/ctrf-report.json}" <<JSON
{
  "results": {
    "tool": { "name": "$tool" },
    "summary": {
      "tests": $tests,
      "passed": $passed,
      "failed": $failed,
      "pending": $pending,
      "skipped": $skipped,
      "other": $other
    }
  }
}
JSON
  printf 'CTRF {"results":{"tool":{"name":"%s"},"summary":{"tests":%d,"passed":%d,"failed":%d,"pending":%d,"skipped":%d,"other":%d}}}\n' \
    "$tool" "$tests" "$passed" "$failed" "$pending" "$skipped" "$other"
  [ "$failed" -eq 0 ]
}

TOOL="$SRC/mayhem/build-test/Plugins/ShaderTool/ShaderTool"
DATA="$SRC/mayhem/testdata"
if [ ! -x "$TOOL" ]; then
  echo "ShaderTool missing at $TOOL — run mayhem/build.sh first" >&2
  emit_ctrf shadertool-golden 0 1
  exit 1
fi
WORK=$(mktemp -d "${TMPDIR:-/tmp}/bn-test.XXXXXX")
trap 'rm -rf "$WORK"' EXIT
passed=0 failed=0
check() { # check <name> <command...>; the command must succeed
  local name="$1"; shift
  if "$@"; then echo "PASS $name"; passed=$((passed+1)); else echo "FAIL $name"; failed=$((failed+1)); fi
}
has() { grep -aqF -- "$2" "$1"; }

# 1) vertex+fragment program -> one cache entry with the translated GLSL ES sources.
"$TOOL" -o "$WORK/prog.bin" "$DATA/basic.vert" "$DATA/basic.frag" > "$WORK/prog.log" 2>&1; rc=$?
check prog_exit_ok           test "$rc" -eq 0
check prog_one_entry         has "$WORK/prog.log" "Successfully compiled and saved 1 shader(s)"
check prog_cache_written     test -s "$WORK/prog.bin"
check prog_attr_renamed      has "$WORK/prog.bin" "layout(location = 0) in vec3 a_position;"
check prog_uv_renamed        has "$WORK/prog.bin" "vUV = a_normal;"
check prog_float_to_vec4     has "$WORK/prog.bin" "uniform vec4 alpha;"
check prog_swizzled_use      has "$WORK/prog.bin" "glFragColor = vec4(c.xyz, c.w * alpha.x);"
check prog_sampler_kept      has "$WORK/prog.bin" "uniform highp sampler2D diffuseSampler;"
check prog_uniform_table     has "$WORK/prog.bin" "worldViewProjection"

# 2) transform feedback vertex shader -> compute shader writing the captured varyings.
"$TOOL" -o "$WORK/tf.bin" -v "$DATA/tf.vert" outPosition,outAge > "$WORK/tf.log" 2>&1; rc=$?
check tf_exit_ok             test "$rc" -eq 0
check tf_one_entry           has "$WORK/tf.log" "Successfully compiled and saved 1 shader(s)"
check tf_compute_version     has "$WORK/tf.bin" "#version 310 es"
check tf_workgroup           has "$WORK/tf.bin" "layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;"
check tf_input_buffer        has "$WORK/tf.bin" "readonly buffer BnTfInputBuffer1"
check tf_params_uniform      has "$WORK/tf.bin" "bnTfParams"

# 3) invalid GLSL must be rejected with glslang's diagnostic and no cache file.
"$TOOL" -o "$WORK/bad.bin" "$DATA/basic.vert" "$DATA/bad.frag" > "$WORK/bad.log" 2>&1; rc=$?
check bad_exit_nonzero       test "$rc" -ne 0
check bad_diagnostic         has "$WORK/bad.log" "'undefinedSymbol' : undeclared identifier"

emit_ctrf shadertool-golden "$passed" "$failed"
