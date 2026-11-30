// Fuzzes Babylon::Plugins::ShaderCompiler::CompileTransformFeedback: WebGL2 transform-feedback
// emulation that rewrites a GLSL ES 3.00 vertex shader into a compute shader writing the captured
// varyings. Input: first line = comma-separated varying names (as ShaderTool -v takes them),
// rest = vertex shader source.
#include <Babylon/Plugins/ShaderCompiler.h>

#include <cstddef>
#include <cstdint>
#include <exception>
#include <sstream>
#include <string>
#include <vector>

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    static Babylon::Plugins::ShaderCompiler compiler;

    const std::string input(reinterpret_cast<const char*>(data), size);
    const auto newline = input.find('\n');
    if (newline == std::string::npos)
    {
        return -1;
    }
    std::vector<std::string> varyings;
    std::stringstream list{input.substr(0, newline)};
    std::string item;
    while (std::getline(list, item, ','))
    {
        if (!item.empty())
        {
            varyings.push_back(item);
        }
    }
    const std::string vertex = input.substr(newline + 1);

    try
    {
        auto info = compiler.CompileTransformFeedback(vertex, varyings);
        (void)info;
    }
    catch (const std::exception&)
    {
    }
    return 0;
}
