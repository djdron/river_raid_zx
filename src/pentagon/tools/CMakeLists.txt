# The Pentagon port's host tools: pncheck (runs the program on Xpeccy+'s Pentagon with no window
# and compares it with the C++ port). Uses the repository's deps/ (make deps at the top).
#
#	cmake -S tools -B build/tools -DCMAKE_BUILD_TYPE=Release
#	cmake --build build/tools
cmake_minimum_required(VERSION 3.13)
project(river_raid_pentagon_tools C CXX)

set(DEPS ${CMAKE_CURRENT_SOURCE_DIR}/../../../deps)
set(XLIB ${DEPS}/xpeccy-plus/src/libxpeccy)
set(RR_SRC ${DEPS}/river_raid/port/src)
set(TS_TOOLS ${CMAKE_CURRENT_SOURCE_DIR}/../../tsconf/tools)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

file(GLOB RR_SOURCES ${RR_SRC}/*.cpp)
add_library(rrcore STATIC ${RR_SOURCES})
target_include_directories(rrcore PUBLIC ${RR_SRC} ${TS_TOOLS})

include(TestBigEndian)
test_big_endian(BIG_ENDIAN)
set(THREADS_PREFER_PTHREAD_FLAG ON)
find_package(Threads REQUIRED)
find_package(ZLIB REQUIRED)
file(GLOB_RECURSE XLIB_SOURCES ${XLIB}/*.c ${XLIB}/*.cpp)
list(REMOVE_ITEM XLIB_SOURCES ${XLIB}/filetypes/unpackers/lh1/bit_stream_reader.c)
add_library(xpeccycore STATIC ${XLIB_SOURCES})
target_include_directories(xpeccycore PUBLIC ${XLIB} ${ZLIB_INCLUDE_DIR})
if(BIG_ENDIAN)
	target_compile_definitions(xpeccycore PUBLIC WORDS_BIG_ENDIAN)
else()
	target_compile_definitions(xpeccycore PUBLIC WORDS_LITTLE_ENDIAN)
endif()
target_compile_options(xpeccycore PRIVATE $<$<COMPILE_LANGUAGE:C>:-std=gnu99> -w)
set_target_properties(xpeccycore PROPERTIES CXX_STANDARD 14)
target_link_libraries(xpeccycore PUBLIC ${ZLIB_LIBRARY} Threads::Threads)

add_executable(pncheck pncheck.cpp)
target_link_libraries(pncheck rrcore xpeccycore)
