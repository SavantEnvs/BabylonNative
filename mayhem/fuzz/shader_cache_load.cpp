// Fuzzes Babylon::Plugins::ShaderCache::Load — the deserializer for the shader cache blob an app
// ships or persists (ShaderTool output, read back at startup) — then re-serializes it with Save.
// Input: the raw cache file bytes.
#include <Babylon/Plugins/ShaderCache.h>

#include <cstddef>
#include <cstdint>
#include <sstream>
#include <string>

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    namespace ShaderCache = Babylon::Plugins::ShaderCache;

    // The cache is a process-wide singleton: start every input from an empty, enabled cache and
    // clear it afterwards, so no state carries from one input to the next.
    ShaderCache::Enable();
    std::istringstream in{std::string(reinterpret_cast<const char*>(data), size), std::ios::binary};
    ShaderCache::Load(in);
    std::ostringstream out{std::ios::binary};
    ShaderCache::Save(out);
    ShaderCache::Clear();
    ShaderCache::Disable();
    return 0;
}
