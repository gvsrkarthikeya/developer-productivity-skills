cmake_minimum_required(VERSION 3.16)
project(inventory LANGUAGES CXX)

if(POLICY CMP0135)
  cmake_policy(SET CMP0135 NEW)
endif()

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

option(INVENTORY_BUILD_TESTS "Build the unit tests (downloads GoogleTest)" ON)

add_library(inventory
  src/inventory.cpp
  src/lots.cpp
  src/csv.cpp
  src/report.cpp
  src/reorder.cpp
)
target_include_directories(inventory PUBLIC include PRIVATE src)

add_executable(inv-cli src/main.cpp)
target_include_directories(inv-cli PRIVATE src)
target_link_libraries(inv-cli PRIVATE inventory)

if(INVENTORY_BUILD_TESTS)
  include(FetchContent)
  FetchContent_Declare(
    googletest
    URL https://github.com/google/googletest/archive/refs/tags/v1.17.0.tar.gz
    URL_HASH SHA256=65fab701d9829d38cb77c14acdc431d2108bfdbf8979e40eb8ae567edf10b27c
  )
  set(BUILD_GMOCK OFF CACHE BOOL "" FORCE)
  set(INSTALL_GTEST OFF CACHE BOOL "" FORCE)
  set(gtest_force_shared_crt ON CACHE BOOL "" FORCE)
  FetchContent_MakeAvailable(googletest)

  enable_testing()
  include(GoogleTest)
  add_executable(inventory_tests
    tests/test_inventory.cpp
    tests/test_lots.cpp
    tests/test_report.cpp
    tests/test_metrics.cpp
  )
  target_include_directories(inventory_tests PRIVATE src)
  target_link_libraries(inventory_tests PRIVATE inventory GTest::gtest_main)
  gtest_discover_tests(inventory_tests)
endif()
