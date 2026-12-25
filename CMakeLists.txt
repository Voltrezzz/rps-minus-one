cmake_minimum_required(VERSION 3.16)
project(MinusOne LANGUAGES CXX)

add_library(minusone_engine src/match.cpp)
target_include_directories(minusone_engine PUBLIC src)
target_compile_features(minusone_engine PUBLIC cxx_std_14)

include(CTest)
if(BUILD_TESTING)
    add_executable(game_rules_test tests/game_rules_test.cpp)
    target_link_libraries(game_rules_test PRIVATE minusone_engine)
    add_test(NAME game_rules COMMAND game_rules_test)

    add_executable(match_test tests/match_test.cpp)
    target_link_libraries(match_test PRIVATE minusone_engine)
    add_test(NAME match_state COMMAND match_test)
endif()

