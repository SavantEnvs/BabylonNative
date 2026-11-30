// Fuzzes the NativeDraco plugin's _native.decodeDracoMesh(typedArray, attributeIds): Draco
// mesh/point-cloud decoding (draco 1.5.7) and BabylonNative's attribute/index extraction into JS
// typed arrays — the KHR_draco_mesh_compression path of Babylon.js glTF loading.
// Input: the compressed Draco buffer.
#include <Babylon/Plugins/NativeDraco.h>

#define BN_FUZZ_INIT(env) Babylon::Plugins::NativeDraco::Initialize(env)
#define BN_FUZZ_SCRIPT R"(
globalThis.__bnFuzz = function (bytes, text) {
    try { _native.decodeDracoMesh(bytes); } catch (e) { }
    _native.decodeDracoMesh(bytes, { position: 0, normal: 1, uv: 2, color: 3 });
};
)"
#include "js_harness.inc"
