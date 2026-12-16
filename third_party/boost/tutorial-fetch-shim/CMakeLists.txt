# FetchContent shim for libigl's boost recipe on Windows.
#
# libigl's cmake/recipes/external/boost.cmake fetches the Boost 1.86 release
# tarball. The tarball layout differs from the Boost superproject git checkout
# in two ways that break the recipe when it is redirected to the git tree:
#
# 1. The tarball ships a real boost\ header directory at the root; the git
#    checkout stores boost\ as git symlinks, which Windows never materializes.
# 2. The 1.89 git checkout's superproject CMakeLists defines real boost_<lib>
#    targets, which collides with the boost_<lib> INTERFACE wrappers the
#    libigl recipe creates afterwards (CMake error CMP0002).
#
# This directory is passed as FETCHCONTENT_SOURCE_DIR_BOOST by
# build_all_tutorial.bat. It provides what the libigl recipe expects from the
# tarball layout, backed by the pinned Boost 1.89.0 submodule:
#
# - boost\version.hpp readable at the shim root: build_all_tutorial.bat
#   merges the per-library header trees into <submodule>\boost and creates
#   the boost\ junction here (git-ignored, regenerated on demand).
# - Boost::<lib> targets for the libraries the libigl recipe wraps, without
#   defining any boost_<lib> target, so no CMP0002 collision.

cmake_minimum_required(VERSION 3.5)

set(BOOST_REAL_DIR ${CMAKE_CURRENT_LIST_DIR}/../boost1.89.0)

# Mirror of the BOOST_LIBRARIES list in libigl's boost.cmake; only these must
# exist as Boost::<lib>. Note the test framework lives in libs/test, but the
# CMake target name is unit_test_framework either way.
set(_BOOST_LIBS
    container regex atomic exception chrono wave context coroutine date_time
    fiber filesystem graph iostreams locale log log_setup unit_test_framework
    math multiprecision program_options timer random serialization system
    thread type_erasure)

add_library(boost_throw_exception_impl STATIC throw_exception_impl.cpp)
target_include_directories(boost_throw_exception_impl PRIVATE "${BOOST_REAL_DIR}")

# FindBoost (module mode) creates Boost::headers after its version check, and
# CGAL::CGAL links that target. Defining it here first makes FindBoost adopt
# ours, so the throw_exception backing library enters CGAL consumers' link
# closures. Do NOT define Boost::boost here: libigl's boost.cmake recipe
# checks `if(TARGET Boost::boost)` as its "already done" guard.
add_library(Boost::headers INTERFACE IMPORTED GLOBAL)
set_target_properties(Boost::headers PROPERTIES
    INTERFACE_INCLUDE_DIRECTORIES "${BOOST_REAL_DIR}")
target_link_libraries(Boost::headers INTERFACE boost_throw_exception_impl)

foreach(lib IN LISTS _BOOST_LIBS)
    if(NOT TARGET Boost::${lib})
        add_library(Boost::${lib} INTERFACE IMPORTED GLOBAL)
        # The superproject root as include prefix resolves boost\... through
        # the merged header tree; per-library include dirs are not
        # self-contained in Boost's git layout.
        set_target_properties(Boost::${lib} PROPERTIES
            INTERFACE_INCLUDE_DIRECTORIES "${BOOST_REAL_DIR}")
        # Every wrapper carries the throw_exception backing library, so any
        # target that pulls in Boost headers through these wrappers also gets
        # the non-template boost::throw_exception definitions (static libs
        # only pull in the object when the symbol is actually referenced).
        target_link_libraries(Boost::${lib} INTERFACE boost_throw_exception_impl)
    endif()
endforeach()

# CGAL 6.1+ requires find_package(Boost 1.74 CONFIG) to succeed, but libigl's
# cgal.cmake recipe calls ignore_package(Boost 1.71.0), which writes a fake
# BoostConfig with version 1.71.0 that CGAL 6.1.4 then rejects. Provide our
# own config with the real version first: an empty config (the targets are
# already defined above) plus a 1.89.0 version file, with Boost_DIR forced so
# the recipe's later set(... CACHE PATH "") without FORCE cannot override it.
include(CMakePackageConfigHelpers)
set(_BOOST_SHIM_CONF_DIR ${CMAKE_CURRENT_BINARY_DIR}/BoostShim)
file(WRITE ${_BOOST_SHIM_CONF_DIR}/BoostConfig.cmake "")
write_basic_package_version_file(
    ${_BOOST_SHIM_CONF_DIR}/BoostConfigVersion.cmake
    VERSION 1.89.0
    COMPATIBILITY AnyNewerVersion)
set(Boost_DIR ${_BOOST_SHIM_CONF_DIR} CACHE PATH
    "Boost config provided by the tutorial-fetch shim (real 1.89.0 headers)" FORCE)
