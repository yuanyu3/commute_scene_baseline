# Copyright (c) 2026. Host personalizer LLM (WSL + libbbpjiuwen.so).
cmake_minimum_required(VERSION 3.16)
project(personalizer_llm LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

get_filename_component(REPO_ROOT "${CMAKE_CURRENT_LIST_DIR}/../.." ABSOLUTE)
list(APPEND CMAKE_MODULE_PATH "${REPO_ROOT}/cmake")
find_package(JiuwenLite REQUIRED MODULE)

set(COMMUTE_SA_ROOT "${REPO_ROOT}/sa_cpp")

add_library(commute_sa_host STATIC
  "${COMMUTE_SA_ROOT}/src/anchors.cpp"
  "${COMMUTE_SA_ROOT}/src/crs.cpp"
  "${COMMUTE_SA_ROOT}/src/theta.cpp"
  "${COMMUTE_SA_ROOT}/src/leave_hsmm.cpp"
  "${COMMUTE_SA_ROOT}/src/scene_engine.cpp"
  "${COMMUTE_SA_ROOT}/src/baseline_runtime.cpp"
  "${COMMUTE_SA_ROOT}/src/radio_evidence.cpp"
  "${COMMUTE_SA_ROOT}/src/pdr_evidence.cpp"
  "${COMMUTE_SA_ROOT}/src/baro_evidence.cpp"
  "${COMMUTE_SA_ROOT}/src/personalization.cpp"
  "${COMMUTE_SA_ROOT}/src/personalization_optimizer.cpp"
  "${COMMUTE_SA_ROOT}/src/evidence_strength_profile.cpp"
  "${COMMUTE_SA_ROOT}/src/context_template.cpp"
  "${COMMUTE_SA_ROOT}/src/personalization_policy.cpp"
  "${COMMUTE_SA_ROOT}/src/product_store.cpp"
  "${COMMUTE_SA_ROOT}/src/evidence_query.cpp"
  "${COMMUTE_SA_ROOT}/src/action_ops.cpp"
  "${COMMUTE_SA_ROOT}/src/theta_eval.cpp"
  "${COMMUTE_SA_ROOT}/src/anchor_reestimate.cpp"
)
target_include_directories(commute_sa_host PUBLIC "${COMMUTE_SA_ROOT}/include")
target_compile_options(commute_sa_host PRIVATE -stdlib=libc++)

add_executable(personalizer_llm
  main.cpp
  register_tools.cpp
)
target_compile_options(personalizer_llm PRIVATE -stdlib=libc++)
target_link_options(personalizer_llm PRIVATE -stdlib=libc++)
target_link_libraries(personalizer_llm PRIVATE
  commute_sa_host
  JiuwenLite::Core
  c++
  c++abi
  pthread
  dl
)
set_target_properties(personalizer_llm PROPERTIES
  BUILD_RPATH "${JIUWEN_LIB_DIR}"
  INSTALL_RPATH "$ORIGIN/../lib"
)
message(STATUS "JIUWEN_ROOT=${JIUWEN_ROOT}")
