cmake_minimum_required(VERSION 3.16)
project(MinusOne LANGUAGES CXX)

add_library(minusone_engine src/match.cpp src/opponent.cpp src/single_player.cpp)
target_include_directories(minusone_engine PUBLIC src)
target_compile_features(minusone_engine PUBLIC cxx_std_14)

add_executable(minusone_cli src/cli.cpp)
target_link_libraries(minusone_cli PRIVATE minusone_engine)

add_executable(minusone_bridge src/bridge.cpp)
target_link_libraries(minusone_bridge PRIVATE minusone_engine)

include(CTest)
if(BUILD_TESTING)
    foreach(test IN ITEMS game_rules match opponent)
        add_executable(${test}_test tests/${test}_test.cpp)
        target_link_libraries(${test}_test PRIVATE minusone_engine)
        add_test(NAME ${test} COMMAND ${test}_test)
    endforeach()
endif()

