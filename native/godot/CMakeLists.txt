# Keep the engine and CLI usable without the bindings, Godot, or Python.
cmake_minimum_required(VERSION 3.24)
include(FetchContent)
find_package(Python3 REQUIRED COMPONENTS Interpreter)

if(NOT EMSCRIPTEN AND (NOT CMAKE_SYSTEM_NAME MATCHES "^(Linux|Windows)$" OR
   NOT CMAKE_SYSTEM_PROCESSOR MATCHES "^(x86_64|AMD64|amd64)$" OR
   NOT CMAKE_SIZEOF_VOID_P EQUAL 8))
    message(FATAL_ERROR "The current extension descriptor targets WebAssembly and Linux and Windows x86-64.")
endif()

if(CMAKE_CONFIGURATION_TYPES)
    message(FATAL_ERROR "Use a single-config generator such as Ninja, one build directory per Godot template.")
endif()
if(MSVC)
    set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>DLL" CACHE STRING "Match the core CRT")
endif()
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS build_profile.json)

# godot-cpp generates bindings for one template type per build directory.
if(CMAKE_BUILD_TYPE STREQUAL "Release")
    set(template_type template_release)
else()
    set(template_type template_debug)
endif()
set(GODOTCPP_TARGET "${template_type}" CACHE STRING "Godot template" FORCE)
set(GODOTCPP_API_VERSION "4.7" CACHE STRING "Godot API" FORCE)
set(GODOTCPP_PRECISION "single" CACHE STRING "Godot precision" FORCE)
set(GODOTCPP_BUILD_PROFILE "${CMAKE_CURRENT_SOURCE_DIR}/build_profile.json" CACHE FILEPATH "Binding profile" FORCE)

# godot-cpp 10.0.1-stable. FETCHCONTENT_SOURCE_DIR_GODOT_CPP supports an offline checkout.
FetchContent_Declare(godot_cpp
    URL https://codeload.github.com/godotengine/godot-cpp/tar.gz/7d69bf214ce5f4bd2a75ce9047f606bdd536e679
    URL_HASH SHA256=a342b531be78c49af85cbec33103c908821fb12bfff940e80bb4ea1cd57579a0
    TLS_VERIFY ON
)
FetchContent_MakeAvailable(godot_cpp)

add_library(minusone_godot SHARED register_types.cpp session.cpp)
target_link_libraries(minusone_godot PRIVATE minusone_engine godot::cpp)
target_compile_features(minusone_godot PRIVATE cxx_std_17)
get_target_property(binding_suffix godot-cpp GODOTCPP_SUFFIX)
set(game_dir "${PROJECT_SOURCE_DIR}/game")
set_target_properties(minusone_godot PROPERTIES
    CXX_VISIBILITY_PRESET hidden
    CXX_EXTENSIONS OFF
    PREFIX "lib"
    OUTPUT_NAME "minusone${binding_suffix}"
    LIBRARY_OUTPUT_DIRECTORY "$<1:${game_dir}/bin>"
    RUNTIME_OUTPUT_DIRECTORY "$<1:${game_dir}/bin>"
)

if(EMSCRIPTEN)
    set_target_properties(minusone_engine PROPERTIES POSITION_INDEPENDENT_CODE ON)
    target_link_options(minusone_godot PRIVATE "-sSIDE_MODULE=1")
    set_target_properties(minusone_godot PROPERTIES SUFFIX ".wasm")
endif()

if(BUILD_TESTING AND NOT EMSCRIPTEN)
    find_program(GODOT_EXECUTABLE NAMES godot4 godot REQUIRED)
    set(test_dir "${PROJECT_SOURCE_DIR}/tests/godot")
    add_executable(minusone_reference "${test_dir}/reference.cpp")
    target_link_libraries(minusone_reference PRIVATE minusone_engine)
    add_test(NAME godot_session
        COMMAND Python3::Interpreter "${test_dir}/check_session.py"
            "${GODOT_EXECUTABLE}" "${game_dir}"
            "$<TARGET_FILE:minusone_godot>" "$<TARGET_FILE:minusone_reference>")
    set_tests_properties(godot_session PROPERTIES TIMEOUT 180)
endif()
