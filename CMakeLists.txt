cmake_minimum_required(VERSION 3.16)
project(MinusOne LANGUAGES CXX)

add_library(minusone_engine src/match.cpp src/opponent.cpp src/single_player.cpp src/timed_session.cpp src/behavior.cpp src/adaptive.cpp)
target_include_directories(minusone_engine PUBLIC src)
target_compile_features(minusone_engine PUBLIC cxx_std_14)

add_executable(minusone_cli src/cli.cpp)
target_link_libraries(minusone_cli PRIVATE minusone_engine)

add_executable(minusone_benchmark EXCLUDE_FROM_ALL tools/benchmark.cpp)
target_link_libraries(minusone_benchmark PRIVATE minusone_engine)

include(CTest)
if(BUILD_TESTING)
    foreach(test IN ITEMS game_rules match opponent timed_session adaptive)
        add_executable(${test}_test tests/${test}_test.cpp)
        target_link_libraries(${test}_test PRIVATE minusone_engine)
        add_test(NAME ${test} COMMAND ${test}_test)
    endforeach()
endif()

option(MINUSONE_BUILD_GODOT "Build the MINUS ONE Godot 4.7 extension" OFF)
if(MINUSONE_BUILD_GODOT)
    set_target_properties(minusone_engine PROPERTIES POSITION_INDEPENDENT_CODE ON)
    add_subdirectory(native/godot)
endif()
