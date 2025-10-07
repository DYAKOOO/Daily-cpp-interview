if(BUILD_TESTING)
  find_package(Catch2 REQUIRED)

  # Main test executable
  add_executable(tests tests.cpp)
  target_link_libraries(
    tests 
    PRIVATE 
    diako_cpp::diako_cpp_warnings
    diako_cpp::diako_cpp_options
    diako_cpp::sample_library
    Catch2::Catch2WithMain
  )
  
  # Disable clang-tidy for test code (third-party macros cause false positives)
  set_target_properties(tests PROPERTIES CXX_CLANG_TIDY "")
  
  add_test(NAME unit_tests COMMAND tests)

  # Constexpr tests 
  add_executable(constexpr_tests constexpr_tests.cpp)
  target_link_libraries(
    constexpr_tests 
    PRIVATE 
    diako_cpp::diako_cpp_warnings
    diako_cpp::diako_cpp_options
    diako_cpp::sample_library
    Catch2::Catch2WithMain
  )
  
  # Also disable clang-tidy for constexpr tests
  set_target_properties(constexpr_tests PROPERTIES CXX_CLANG_TIDY "")
  
  add_test(NAME constexpr_unit_tests COMMAND constexpr_tests)

endif()