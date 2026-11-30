// Fuzzes the Canvas polyfill's CSS colour parser (Polyfills/Canvas/Source/Colors.h StringToColor:
// hex, rgb()/rgba()/hsl()/hsla(), named colours) through _native.Canvas.parseColor, the entry
// Babylon.js uses for fillStyle/strokeStyle strings. Input: the colour string.
#include <Babylon/Polyfills/Canvas.h>
// Kept alive for the process lifetime like the runtime (never destroyed: its teardown belongs on
// the JS thread, which outlives main's static destructors).
static Babylon::Polyfills::Canvas* g_canvas;
#define BN_FUZZ_INIT(env) g_canvas = new Babylon::Polyfills::Canvas(Babylon::Polyfills::Canvas::Initialize(env))
#define BN_FUZZ_SCRIPT R"(
globalThis.__bnFuzz = function (bytes, text) {
    _native.Canvas.parseColor(text);
};
)"
#include "js_harness.inc"
