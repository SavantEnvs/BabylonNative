// Fuzzes Babylon::Plugins::ShaderCompiler::CompileCompute (GPU particle / compute path):
// glslang front end for GLSL ES 3.10 compute, the uniform rename/retype traversers, SPIRV-Cross
// and the bgfx compute-shader blob writer. Input: the whole compute shader source.
#include <Babylon/Plugins/ShaderCompiler.h>

#include <cstddef>
#include <cstdint>
#include <exception>
#include <string>

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    static Babylon::Plugins::ShaderCompiler compiler;

    // NUL-terminated copy: glslang reads the source as a C string, as with every real caller.
    const std::string source(reinterpret_cast<const char*>(data), size);
    try
    {
        auto info = compiler.CompileCompute(source);
        (void)info;
    }
    catch (const std::exception&)
    {
    }
    return 0;
}
