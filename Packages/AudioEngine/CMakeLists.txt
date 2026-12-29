# Builds the C++ part of the audio engine and its tests on Linux. The app builds the
# same sources with Package.swift.
cmake_minimum_required(VERSION 4.2)
project(AudioCore LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_C_STANDARD 17)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)
# The code has no modules, so there is no need to look for them.
set(CMAKE_CXX_SCAN_FOR_MODULES OFF)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# The kind of run: the sanitizers contradict each other, so each run has its own.
set(SANITIZERS "" CACHE STRING "Sanitizers for -fsanitize, such as address,undefined")

if(CMAKE_CXX_COMPILER_ID STREQUAL "Clang")
    set(WARNINGS
        -Weverything
        -Werror
        # Warns about every feature that C++98 lacks; the code is C++20.
        -Wno-c++98-compat
        -Wno-c++98-compat-pedantic
        # The same for C: declarations after statements came with C99.
        $<$<COMPILE_LANGUAGE:C>:-Wno-declaration-after-statement>
        # Reports the gaps that the compiler leaves in a struct for alignment; they are harmless.
        -Wno-padded
        # Demands that every caller states that it does not hold a private lock.
        -Wno-thread-safety-negative)
else()
    # GCC has no option for all of its warnings, so the ones beyond -Wextra stand here. Left out
    # are, for example, -Wsuggest-attribute, which only advises, and -Weffc++, which contradicts
    # the rules of clang-tidy.
    set(WARNINGS
        -Wall
        -Wextra
        -Wpedantic
        -Werror
        -Walloc-zero
        -Walloca
        -Warith-conversion
        -Wbidi-chars=any
        -Wcast-align=strict
        -Wcast-qual
        -Wconversion
        -Wdate-time
        -Wdouble-promotion
        -Wduplicated-branches
        -Wduplicated-cond
        -Wfloat-equal
        -Wformat=2
        -Wformat-overflow=2
        -Wformat-signedness
        -Wformat-truncation=2
        -Wimplicit-fallthrough=5
        -Winvalid-utf8
        -Wlogical-op
        -Wmissing-declarations
        -Wnull-dereference
        -Wredundant-decls
        -Wshadow
        -Wshift-overflow=2
        -Wsign-conversion
        -Wstringop-overflow=4
        -Wswitch-default
        -Wswitch-enum
        -Wundef
        -Wunused-const-variable=1
        -Wunused-macros
        -Wuse-after-free=3
        -Wvla
        $<$<COMPILE_LANGUAGE:CXX>:-Wcatch-value=3>
        $<$<COMPILE_LANGUAGE:CXX>:-Wconditionally-supported>
        $<$<COMPILE_LANGUAGE:CXX>:-Wctor-dtor-privacy>
        $<$<COMPILE_LANGUAGE:CXX>:-Wdeprecated-copy-dtor>
        $<$<COMPILE_LANGUAGE:CXX>:-Wextra-semi>
        $<$<COMPILE_LANGUAGE:CXX>:-Wmismatched-tags>
        $<$<COMPILE_LANGUAGE:CXX>:-Wnon-virtual-dtor>
        $<$<COMPILE_LANGUAGE:CXX>:-Wold-style-cast>
        $<$<COMPILE_LANGUAGE:CXX>:-Woverloaded-virtual=2>
        $<$<COMPILE_LANGUAGE:CXX>:-Wplacement-new=2>
        $<$<COMPILE_LANGUAGE:CXX>:-Wsign-promo>
        $<$<COMPILE_LANGUAGE:CXX>:-Wsuggest-override>
        $<$<COMPILE_LANGUAGE:CXX>:-Wuseless-cast>
        $<$<COMPILE_LANGUAGE:CXX>:-Wzero-as-null-pointer-constant>)
endif()

add_library(warnings INTERFACE)
target_compile_options(warnings INTERFACE ${WARNINGS})

add_library(checks INTERFACE)
# Both standard libraries check every index.
target_compile_definitions(checks INTERFACE
    _LIBCPP_HARDENING_MODE=_LIBCPP_HARDENING_MODE_DEBUG
    _GLIBCXX_ASSERTIONS)
if(SANITIZERS)
    # Every finding ends the test run.
    target_compile_options(checks INTERFACE
        -fsanitize=${SANITIZERS} -fno-sanitize-recover=all -fno-omit-frame-pointer)
    target_link_options(checks INTERFACE -fsanitize=${SANITIZERS})
endif()

add_library(audio_core STATIC
    Sources/AudioCore/attack_finder.cpp
    Sources/AudioCore/attack_map.cpp
    Sources/AudioCore/audio_core.cpp
    Sources/AudioCore/click_synth.cpp
    Sources/AudioCore/engine.cpp
    Sources/AudioCore/leveling.cpp
    Sources/AudioCore/limiter.cpp
    Sources/AudioCore/loudness.cpp
    Sources/AudioCore/novelty.cpp
    Sources/AudioCore/parts.cpp
    Sources/AudioCore/player.cpp
    Sources/AudioCore/position_log.cpp
    Sources/AudioCore/recording_layer.cpp
    Sources/AudioCore/recording_player.cpp
    Sources/AudioCore/recording_voice.cpp
    Sources/AudioCore/recordings.cpp
    Sources/AudioCore/stretcher.cpp
    Sources/AudioCore/time_map.cpp)
target_include_directories(audio_core PUBLIC Sources/AudioCore/include PRIVATE Sources/AudioCore)
target_link_libraries(audio_core PUBLIC checks PRIVATE warnings)
if(CMAKE_CXX_COMPILER_ID STREQUAL "Clang")
    # Clang then finds every use of a guarded member without its mutex. This needs the standard
    # library of LLVM, with which scripts/test-audio-core.sh builds.
    target_compile_definitions(audio_core PRIVATE SHEDLIGHT_CHECKS_LOCKS)
endif()

add_library(catch2 STATIC "${CATCH2_DIRECTORY}/catch_amalgamated.cpp")
target_include_directories(catch2 SYSTEM PUBLIC "${CATCH2_DIRECTORY}")
target_link_libraries(catch2 PUBLIC checks)

add_executable(audio_core_tests
    Tests/AudioCoreTests/c_interface.c
    Tests/AudioCoreTests/click_tests.cpp
    Tests/AudioCoreTests/input_tests.cpp
    Tests/AudioCoreTests/interface_tests.cpp
    Tests/AudioCoreTests/leveling_tests.cpp
    Tests/AudioCoreTests/mix_tests.cpp
    Tests/AudioCoreTests/move_tests.cpp
    Tests/AudioCoreTests/recordings_tests.cpp
    Tests/AudioCoreTests/replace_tests.cpp
    Tests/AudioCoreTests/round_tests.cpp
    Tests/AudioCoreTests/stretch_tests.cpp
    Tests/AudioCoreTests/studio.cpp
    Tests/AudioCoreTests/transport_tests.cpp)
target_link_libraries(audio_core_tests PRIVATE audio_core catch2 warnings)
