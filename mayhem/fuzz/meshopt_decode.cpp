// Fuzzes the NativeMeshopt plugin's _native.decodeMeshopt(source, count, stride, mode, filter):
// meshoptimizer's vertex/index/sequence decoders and filters plus the plugin's size validation —
// the EXT_meshopt_compression path of Babylon.js glTF loading.
// Input: byte 0 = mode, byte 1 = filter, bytes 2-3 = count (LE), byte 4 = stride, rest = encoded data.
#include <Babylon/Plugins/NativeMeshopt.h>

#define BN_FUZZ_INIT(env) Babylon::Plugins::NativeMeshopt::Initialize(env)
#define BN_FUZZ_SCRIPT R"(
globalThis.__bnFuzz = function (bytes, text) {
    if (bytes.length < 5) return;
    const modes = ["ATTRIBUTES", "TRIANGLES", "INDICES"];
    const filters = [undefined, "NONE", "OCTAHEDRAL", "QUATERNION", "EXPONENTIAL"];
    const mode = modes[bytes[0] % modes.length];
    const filter = filters[bytes[1] % filters.length];
    const count = bytes[2] | (bytes[3] << 8);
    const stride = bytes[4];
    const source = bytes.subarray(5);
    if (filter === undefined) _native.decodeMeshopt(source, count, stride, mode);
    else _native.decodeMeshopt(source, count, stride, mode, filter);
};
)"
#include "js_harness.inc"
