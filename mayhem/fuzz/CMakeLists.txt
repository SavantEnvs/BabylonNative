# Fuzz-harness wrapper project: pulls in the whole upstream BabylonNative build unchanged
# (add_subdirectory of the repo root) and adds one libFuzzer executable per harness, linked
# against upstream's own library targets so every transitive dependency comes along.
cmake_minimum_required(VERSION 3.21)
project(BabylonNativeFuzz C CXX)

option(BN_FUZZ_STANDALONE "Link the harnesses against STANDALONE_MAIN_OBJ instead of libFuzzer" OFF)
set(BN_FUZZ_ENGINE "-fsanitize=fuzzer" CACHE STRING "libFuzzer link flag")
set(STANDALONE_MAIN_OBJ "" CACHE FILEPATH "Pre-compiled run-once driver object")
set(LSAN_OFF_OBJ "" CACHE FILEPATH "Object defining __lsan_is_turned_off")

add_subdirectory("${CMAKE_CURRENT_SOURCE_DIR}/../.." babylon)

function(bn_fuzzer name src)
    foreach(variant fuzz standalone)
        if(variant STREQUAL "fuzz")
            set(exe ${name})
        else()
            set(exe ${name}-standalone)
        endif()
        add_executable(${exe} ${src})
        target_link_libraries(${exe} PRIVATE ${ARGN})
        target_compile_features(${exe} PRIVATE cxx_std_20)
        if(LSAN_OFF_OBJ)
            target_link_libraries(${exe} PRIVATE "${LSAN_OFF_OBJ}")
        endif()
        if(variant STREQUAL "fuzz")
            target_link_options(${exe} PRIVATE ${BN_FUZZ_ENGINE})
        else()
            target_link_libraries(${exe} PRIVATE "${STANDALONE_MAIN_OBJ}")
        endif()
    endforeach()
endfunction()

bn_fuzzer(fuzz_shader_compile           shader_compile.cpp           ShaderCompilerInternal)
bn_fuzzer(fuzz_shader_compute           shader_compute.cpp           ShaderCompilerInternal)
bn_fuzzer(fuzz_shader_transform_feedback shader_transform_feedback.cpp ShaderCompilerInternal)
bn_fuzzer(fuzz_shader_cache_load        shader_cache_load.cpp        ShaderCache ShaderCacheInternal)

# JS-glue harnesses: one AppRuntime (QuickJS) + the upstream plugin under test, fixed script.
# Canvas.a references bimg::imageParse (Image.cpp) but upstream gets bimg_decode from NativeEngine.
bn_fuzzer(fuzz_canvas_path2d   canvas_path2d.cpp   AppRuntime Canvas bimg_decode)
bn_fuzzer(fuzz_canvas_color    canvas_color.cpp    AppRuntime Canvas bimg_decode)
bn_fuzzer(fuzz_draco_decode    draco_decode.cpp    AppRuntime NativeDraco)
bn_fuzzer(fuzz_meshopt_decode  meshopt_decode.cpp  AppRuntime NativeMeshopt)
