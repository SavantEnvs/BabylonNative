// Shared driver for the JS-glue harnesses. Each including file defines:
//   BN_FUZZ_INIT(env)  — the upstream plugin/polyfill Initialize calls the target needs
//   BN_FUZZ_SCRIPT     — JS that defines globalThis.__bnFuzz(bytes: Uint8Array, text: string)
// One Babylon::AppRuntime (QuickJS) lives for the whole process, as in an app; every input is
// handed to the fixed script as a fresh Uint8Array copy plus a Latin-1 string of the same bytes,
// exactly the values Babylon.js would pass to these natives. JS exceptions (the natives' error
// path for bad input) are caught inside the script; native memory errors still crash.
#include <Babylon/AppRuntime.h>
#include <napi/env.h>

#include <cstddef>
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <future>
#include <iostream>

namespace
{
    constexpr const char* BN_FUZZ_PRELUDE = R"(
globalThis.__bnFuzzRun = function (bytes) {
    let text = "";
    for (let i = 0; i < bytes.length; i += 4096) {
        text += String.fromCharCode.apply(null, bytes.subarray(i, i + 4096));
    }
    try { globalThis.__bnFuzz(bytes, text); } catch (e) { }
};
)";

    Babylon::AppRuntime& Runtime()
    {
        // Created once and intentionally never destroyed (libFuzzer exits without unwinding).
        static Babylon::AppRuntime* runtime = [] {
            Babylon::AppRuntime::Options options{};
            options.UnhandledExceptionHandler = [](const Napi::Error& error) {
                std::cerr << "unhandled JS exception: " << Napi::GetErrorString(error) << std::endl;
                std::abort();
            };
            auto* rt = new Babylon::AppRuntime(options);
            std::promise<void> ready;
            rt->Dispatch([&](Napi::Env env) {
                BN_FUZZ_INIT(env);
                Napi::Eval(env, BN_FUZZ_SCRIPT, "bn-fuzz.js");
                Napi::Eval(env, BN_FUZZ_PRELUDE, "bn-fuzz-prelude.js");
                ready.set_value();
            });
            ready.get_future().wait();
            return rt;
        }();
        return *runtime;
    }
}

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size)
{
    auto& runtime = Runtime();
    std::promise<void> done;
    runtime.Dispatch([&](Napi::Env env) {
        auto buffer = Napi::ArrayBuffer::New(env, size);
        if (size != 0)
        {
            std::memcpy(buffer.Data(), data, size);
        }
        auto bytes = Napi::Uint8Array::New(env, size, buffer, 0);
        env.Global().Get("__bnFuzzRun").As<Napi::Function>().Call({bytes});
        done.set_value();
    });
    done.get_future().wait();
    return 0;
}
