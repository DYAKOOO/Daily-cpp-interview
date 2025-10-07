include(cmake/SystemLink.cmake)
include(cmake/LibFuzzer.cmake)
include(CMakeDependentOption)
include(CheckCXXCompilerFlag)


include(CheckCXXSourceCompiles)


macro(diako_cpp_supports_sanitizers)
  if((CMAKE_CXX_COMPILER_ID MATCHES ".*Clang.*" OR CMAKE_CXX_COMPILER_ID MATCHES ".*GNU.*") AND NOT WIN32)

    message(STATUS "Sanity checking UndefinedBehaviorSanitizer, it should be supported on this platform")
    set(TEST_PROGRAM "int main() { return 0; }")

    # Check if UndefinedBehaviorSanitizer works at link time
    set(CMAKE_REQUIRED_FLAGS "-fsanitize=undefined")
    set(CMAKE_REQUIRED_LINK_OPTIONS "-fsanitize=undefined")
    check_cxx_source_compiles("${TEST_PROGRAM}" HAS_UBSAN_LINK_SUPPORT)

    if(HAS_UBSAN_LINK_SUPPORT)
      message(STATUS "UndefinedBehaviorSanitizer is supported at both compile and link time.")
      set(SUPPORTS_UBSAN ON)
    else()
      message(WARNING "UndefinedBehaviorSanitizer is NOT supported at link time.")
      set(SUPPORTS_UBSAN OFF)
    endif()
  else()
    set(SUPPORTS_UBSAN OFF)
  endif()

  if((CMAKE_CXX_COMPILER_ID MATCHES ".*Clang.*" OR CMAKE_CXX_COMPILER_ID MATCHES ".*GNU.*") AND WIN32)
    set(SUPPORTS_ASAN OFF)
  else()
    if (NOT WIN32)
      message(STATUS "Sanity checking AddressSanitizer, it should be supported on this platform")
      set(TEST_PROGRAM "int main() { return 0; }")

      # Check if AddressSanitizer works at link time
      set(CMAKE_REQUIRED_FLAGS "-fsanitize=address")
      set(CMAKE_REQUIRED_LINK_OPTIONS "-fsanitize=address")
      check_cxx_source_compiles("${TEST_PROGRAM}" HAS_ASAN_LINK_SUPPORT)

      if(HAS_ASAN_LINK_SUPPORT)
        message(STATUS "AddressSanitizer is supported at both compile and link time.")
        set(SUPPORTS_ASAN ON)
      else()
        message(WARNING "AddressSanitizer is NOT supported at link time.")
        set(SUPPORTS_ASAN OFF)
      endif()
    else()
      set(SUPPORTS_ASAN ON)
    endif()
  endif()
endmacro()

macro(diako_cpp_setup_options)
  option(diako_cpp_ENABLE_HARDENING "Enable hardening" ON)
  option(diako_cpp_ENABLE_COVERAGE "Enable coverage reporting" OFF)
  cmake_dependent_option(
    diako_cpp_ENABLE_GLOBAL_HARDENING
    "Attempt to push hardening options to built dependencies"
    ON
    diako_cpp_ENABLE_HARDENING
    OFF)

  diako_cpp_supports_sanitizers()

  if(NOT PROJECT_IS_TOP_LEVEL OR diako_cpp_PACKAGING_MAINTAINER_MODE)
    option(diako_cpp_ENABLE_IPO "Enable IPO/LTO" OFF)
    option(diako_cpp_WARNINGS_AS_ERRORS "Treat Warnings As Errors" OFF)
    option(diako_cpp_ENABLE_USER_LINKER "Enable user-selected linker" OFF)
    option(diako_cpp_ENABLE_SANITIZER_ADDRESS "Enable address sanitizer" OFF)
    option(diako_cpp_ENABLE_SANITIZER_LEAK "Enable leak sanitizer" OFF)
    option(diako_cpp_ENABLE_SANITIZER_UNDEFINED "Enable undefined sanitizer" OFF)
    option(diako_cpp_ENABLE_SANITIZER_THREAD "Enable thread sanitizer" OFF)
    option(diako_cpp_ENABLE_SANITIZER_MEMORY "Enable memory sanitizer" OFF)
    option(diako_cpp_ENABLE_UNITY_BUILD "Enable unity builds" OFF)
    option(diako_cpp_ENABLE_CLANG_TIDY "Enable clang-tidy" OFF)
    option(diako_cpp_ENABLE_CPPCHECK "Enable cpp-check analysis" OFF)
    option(diako_cpp_ENABLE_PCH "Enable precompiled headers" OFF)
    option(diako_cpp_ENABLE_CACHE "Enable ccache" OFF)
  else()
    option(diako_cpp_ENABLE_IPO "Enable IPO/LTO" ON)
    option(diako_cpp_WARNINGS_AS_ERRORS "Treat Warnings As Errors" ON)
    option(diako_cpp_ENABLE_USER_LINKER "Enable user-selected linker" OFF)
    option(diako_cpp_ENABLE_SANITIZER_ADDRESS "Enable address sanitizer" ${SUPPORTS_ASAN})
    option(diako_cpp_ENABLE_SANITIZER_LEAK "Enable leak sanitizer" OFF)
    option(diako_cpp_ENABLE_SANITIZER_UNDEFINED "Enable undefined sanitizer" ${SUPPORTS_UBSAN})
    option(diako_cpp_ENABLE_SANITIZER_THREAD "Enable thread sanitizer" OFF)
    option(diako_cpp_ENABLE_SANITIZER_MEMORY "Enable memory sanitizer" OFF)
    option(diako_cpp_ENABLE_UNITY_BUILD "Enable unity builds" OFF)
    option(diako_cpp_ENABLE_CLANG_TIDY "Enable clang-tidy" ON)
    option(diako_cpp_ENABLE_CPPCHECK "Enable cpp-check analysis" ON)
    option(diako_cpp_ENABLE_PCH "Enable precompiled headers" OFF)
    option(diako_cpp_ENABLE_CACHE "Enable ccache" ON)
  endif()

  if(NOT PROJECT_IS_TOP_LEVEL)
    mark_as_advanced(
      diako_cpp_ENABLE_IPO
      diako_cpp_WARNINGS_AS_ERRORS
      diako_cpp_ENABLE_USER_LINKER
      diako_cpp_ENABLE_SANITIZER_ADDRESS
      diako_cpp_ENABLE_SANITIZER_LEAK
      diako_cpp_ENABLE_SANITIZER_UNDEFINED
      diako_cpp_ENABLE_SANITIZER_THREAD
      diako_cpp_ENABLE_SANITIZER_MEMORY
      diako_cpp_ENABLE_UNITY_BUILD
      diako_cpp_ENABLE_CLANG_TIDY
      diako_cpp_ENABLE_CPPCHECK
      diako_cpp_ENABLE_COVERAGE
      diako_cpp_ENABLE_PCH
      diako_cpp_ENABLE_CACHE)
  endif()

  diako_cpp_check_libfuzzer_support(LIBFUZZER_SUPPORTED)
  if(LIBFUZZER_SUPPORTED AND (diako_cpp_ENABLE_SANITIZER_ADDRESS OR diako_cpp_ENABLE_SANITIZER_THREAD OR diako_cpp_ENABLE_SANITIZER_UNDEFINED))
    set(DEFAULT_FUZZER ON)
  else()
    set(DEFAULT_FUZZER OFF)
  endif()

  option(diako_cpp_BUILD_FUZZ_TESTS "Enable fuzz testing executable" ${DEFAULT_FUZZER})

endmacro()

macro(diako_cpp_global_options)
  if(diako_cpp_ENABLE_IPO)
    include(cmake/InterproceduralOptimization.cmake)
    diako_cpp_enable_ipo()
  endif()

  diako_cpp_supports_sanitizers()

  if(diako_cpp_ENABLE_HARDENING AND diako_cpp_ENABLE_GLOBAL_HARDENING)
    include(cmake/Hardening.cmake)
    if(NOT SUPPORTS_UBSAN 
       OR diako_cpp_ENABLE_SANITIZER_UNDEFINED
       OR diako_cpp_ENABLE_SANITIZER_ADDRESS
       OR diako_cpp_ENABLE_SANITIZER_THREAD
       OR diako_cpp_ENABLE_SANITIZER_LEAK)
      set(ENABLE_UBSAN_MINIMAL_RUNTIME FALSE)
    else()
      set(ENABLE_UBSAN_MINIMAL_RUNTIME TRUE)
    endif()
    message("${diako_cpp_ENABLE_HARDENING} ${ENABLE_UBSAN_MINIMAL_RUNTIME} ${diako_cpp_ENABLE_SANITIZER_UNDEFINED}")
    diako_cpp_enable_hardening(diako_cpp_options ON ${ENABLE_UBSAN_MINIMAL_RUNTIME})
  endif()
endmacro()

macro(diako_cpp_local_options)
  if(PROJECT_IS_TOP_LEVEL)
    include(cmake/StandardProjectSettings.cmake)
  endif()

  add_library(diako_cpp_warnings INTERFACE)
  add_library(diako_cpp_options INTERFACE)

  include(cmake/CompilerWarnings.cmake)
  diako_cpp_set_project_warnings(
    diako_cpp_warnings
    ${diako_cpp_WARNINGS_AS_ERRORS}
    ""
    ""
    ""
    "")

  if(diako_cpp_ENABLE_USER_LINKER)
    include(cmake/Linker.cmake)
    diako_cpp_configure_linker(diako_cpp_options)
  endif()

  include(cmake/Sanitizers.cmake)
  diako_cpp_enable_sanitizers(
    diako_cpp_options
    ${diako_cpp_ENABLE_SANITIZER_ADDRESS}
    ${diako_cpp_ENABLE_SANITIZER_LEAK}
    ${diako_cpp_ENABLE_SANITIZER_UNDEFINED}
    ${diako_cpp_ENABLE_SANITIZER_THREAD}
    ${diako_cpp_ENABLE_SANITIZER_MEMORY})

  set_target_properties(diako_cpp_options PROPERTIES UNITY_BUILD ${diako_cpp_ENABLE_UNITY_BUILD})

  if(diako_cpp_ENABLE_PCH)
    target_precompile_headers(
      diako_cpp_options
      INTERFACE
      <vector>
      <string>
      <utility>)
  endif()

  if(diako_cpp_ENABLE_CACHE)
    include(cmake/Cache.cmake)
    diako_cpp_enable_cache()
  endif()

  include(cmake/StaticAnalyzers.cmake)
  if(diako_cpp_ENABLE_CLANG_TIDY)
    diako_cpp_enable_clang_tidy(diako_cpp_options ${diako_cpp_WARNINGS_AS_ERRORS})
  endif()

  if(diako_cpp_ENABLE_CPPCHECK)
    diako_cpp_enable_cppcheck(${diako_cpp_WARNINGS_AS_ERRORS} "" # override cppcheck options
    )
  endif()

  if(diako_cpp_ENABLE_COVERAGE)
    include(cmake/Tests.cmake)
    diako_cpp_enable_coverage(diako_cpp_options)
  endif()

  if(diako_cpp_WARNINGS_AS_ERRORS)
    check_cxx_compiler_flag("-Wl,--fatal-warnings" LINKER_FATAL_WARNINGS)
    if(LINKER_FATAL_WARNINGS)
      # This is not working consistently, so disabling for now
      # target_link_options(diako_cpp_options INTERFACE -Wl,--fatal-warnings)
    endif()
  endif()

  if(diako_cpp_ENABLE_HARDENING AND NOT diako_cpp_ENABLE_GLOBAL_HARDENING)
    include(cmake/Hardening.cmake)
    if(NOT SUPPORTS_UBSAN 
       OR diako_cpp_ENABLE_SANITIZER_UNDEFINED
       OR diako_cpp_ENABLE_SANITIZER_ADDRESS
       OR diako_cpp_ENABLE_SANITIZER_THREAD
       OR diako_cpp_ENABLE_SANITIZER_LEAK)
      set(ENABLE_UBSAN_MINIMAL_RUNTIME FALSE)
    else()
      set(ENABLE_UBSAN_MINIMAL_RUNTIME TRUE)
    endif()
    diako_cpp_enable_hardening(diako_cpp_options OFF ${ENABLE_UBSAN_MINIMAL_RUNTIME})
  endif()

endmacro()
