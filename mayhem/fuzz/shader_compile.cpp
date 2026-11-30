// Fuzzes Babylon::Plugins::ShaderCompiler::Compile — the path every Babylon.js GLSL program takes
// (NativeEngine::CreateProgram / ShaderTool): glslang front end, BabylonNative's AST traversers,
// SPIR-V emission and SPIRV-Cross back to GLSL ES, then the bgfx shader blob writer.
// Input: <vertex GLSL> NUL <fragment GLSL>. Inputs without the NUL separator are rejected.
#include <Babylon/Plugins/ShaderCompiler.h>

#include <cstddef>
#include <cstdint>
#include <cstring>
#include <exception>
#include <string>

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    // The compiler wraps glslang's process-wide init/finalize; upstream keeps one instance per
    // engine, and it holds no per-compile state, so one instance is reused for every input.
    static Babylon::Plugins::ShaderCompiler compiler;

    const auto* sep = static_cast<const uint8_t*>(std::memchr(data, 0, size));
    if (sep == nullptr)
    {
        return -1;
    }
    // Real callers pass std::string-backed sources (NUL-terminated); glslang reads them as C strings.
    const std::string vertex(reinterpret_cast<const char*>(data), sep - data);
    const std::string fragment(reinterpret_cast<const char*>(sep + 1), size - (sep - data) - 1);

    try
    {
        auto info = compiler.Compile(vertex, fragment);
        (void)info;
    }
    catch (const std::exception&)
    {
        // Compile errors are reported as exceptions (std::runtime_error / spirv_cross::CompilerError).
    }
    return 0;
}
