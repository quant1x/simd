cmake_minimum_required(VERSION 3.25)

# C++ 侧清单: 只有薄封装(头文件库)、用例与参考值生成器。工具链为 MSVC v143 + CMake + Conan,
# 依赖与工具链生成见 conanfile.py, 预设见 CMakePresets.json。

project(simd LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# MSVC 并行编译时多个 CL.EXE 争用同一 .pdb, /FS 串行化写入。
if(MSVC)
    add_compile_options(/FS /W4 /utf-8)
endif()

# 单配置收敛: 默认只产 Release, 避免多配置生成器对未安装配置报错。
set(CMAKE_CONFIGURATION_TYPES Release CACHE STRING "默认仅构建 Release 单配置")
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

option(SIMD_BUILD_TESTS "构建 C++ 单元测试" ON)

# SIMD 薄封装: simd_xsimd.h, 只做类型别名与转发, 语义锚点为 xsimd 14.3.0。
find_package(xsimd REQUIRED)
add_library(simd INTERFACE)
target_include_directories(simd INTERFACE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(simd INTERFACE xsimd::xsimd)

# 参考值生成器: 与 xsimd 的 AVX2 + FMA 构建同口径, 并关掉隐式乘加融合
# (参考值绑定 -ffp-contract=off; MSVC 的 /fp:precise 等效)。
add_executable(simd_ref EXCLUDE_FROM_ALL simd_xsimd_ref.cpp)
target_link_libraries(simd_ref PRIVATE simd)
target_compile_definitions(simd_ref PRIVATE SIMD_XSIMD_REF_BUILD)
if(MSVC)
    target_compile_options(simd_ref PRIVATE /arch:AVX2 /fp:precise)
else()
    target_compile_options(simd_ref PRIVATE -mavx2 -mfma -ffp-contract=off)
endif()

if(SIMD_BUILD_TESTS)
    enable_testing()
    add_executable(simd_test simd_xsimd_test.cpp)
    target_link_libraries(simd_test PRIVATE simd)
    add_test(NAME simd COMMAND simd_test)
endif()
