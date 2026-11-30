// Fuzzes the Canvas polyfill's Path2D(svgPathData) constructor: nanosvg's SVG path parser
// (nsvg__parsePath) and the command-list building in Polyfills/Canvas/Source/Path2D.cpp, then
// Path2D.addPath copying the parsed commands. Input: the SVG path "d" string.
#include <Babylon/Polyfills/Canvas.h>
// Kept alive for the process lifetime like the runtime (never destroyed: its teardown belongs on
// the JS thread, which outlives main's static destructors).
static Babylon::Polyfills::Canvas* g_canvas;
#define BN_FUZZ_INIT(env) g_canvas = new Babylon::Polyfills::Canvas(Babylon::Polyfills::Canvas::Initialize(env))
#define BN_FUZZ_SCRIPT R"(
globalThis.__bnFuzz = function (bytes, text) {
    const p = new Path2D(text);
    const q = new Path2D();
    q.addPath(p);
    q.closePath();
    new Path2D(q);
};
)"
#include "js_harness.inc"
