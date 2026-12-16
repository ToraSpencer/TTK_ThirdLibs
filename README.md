# TTK_ThirdLibs

Tora's toolkit - third libraries：以 git submodule 方式托管第三方开源库。

## 本文目录

- [1. 仓库内容](#1-仓库内容)
- [2. 快速开始](#2-快速开始)
  - [2.1. 克隆并拉取依赖](#21-克隆并拉取依赖)
  - [2.2. 在 CMake 中使用](#22-在-cmake-中使用)
  - [2.3. 预编译与安装](#23-预编译与安装)
- [3. 注意事项](#3-注意事项)

## 1. 仓库内容

| 项目 | 说明 |
|---|---|
| Boost | 1.89.0（tag `boost-1.89.0`，固定 commit `ef7fea3471`），位于 `third_party/boost/boost1.89.0`（`boostorg/boost` 超级项目） |
| Boost 初始化 | 170 / 170 个嵌套子模块全部初始化（浅克隆 `--depth 1`）；安装脚本需要完整头文件 |
| Eigen | 3.4.0（tag `3.4.0`，固定 commit `3147391d94`），位于 `third_party/eigen/eigen3.4.0`（GitLab `libeigen/eigen` 官方仓库）；header-only，无嵌套子模块 |
| OpenMesh | 7.0（tag `OpenMesh-7.0`，固定 commit `d1fdd45c`），位于 `third_party/openmesh/openmesh7.0`；官方 Git 服务器不可达，使用 GitLab.com 镜像，内容已与官方 7.0 发行包逐文件校验一致 |
| GTest | 1.5.0（tag `release-1.5.0`，固定 commit `c9d6f5e0`），位于 `third_party/gtest/gtest1.5.0`；上游 CMake 无 install 规则且强制 `/MT`，仓库内提供包装工程 `third_party/gtest/CMakeLists.txt` |
| Dear ImGui | 1.93.0（tag `v1.93.0`，固定 commit `c1aaac65`），位于 `third_party/imgui/imgui1.93.0`（`ocornut/imgui`）；源码级库，上游无 CMakeLists 与 install 规则，仓库内提供包装工程 `third_party/imgui/CMakeLists.txt`（编 Win32 + DX11 后端） |
| GLFW | 3.4.0（tag `3.4.0`，固定 commit `3327050c`），位于 `third_party/glfw/glfw3.4.0`（`glfw/glfw`）；OpenGL 窗口与输入上下文，供 libigl 的 igl::glfw 模块经 `FETCHCONTENT_SOURCE_DIR_GLFW` 使用，也独立安装 |
| glad | libigl-glad @ commit `651a4251`（目录名 `third_party/glad/glad-651a4251`，`libigl/libigl-glad`）；glad 0.1.34 生成的 OpenGL 4.1 core loader，供 libigl 的 igl::opengl 模块经 `FETCHCONTENT_SOURCE_DIR_GLAD` 使用，也独立安装 |
| libigl | 2.6.4（tag `v2.6.4`，gitlink 固定 commit `7100764c`），位于 `third_party/libigl/libigl2.6.4`（`libigl/libigl`）；本体编 core+opengl+glfw 静态库（`igl::opengl::glfw::Viewer` 可用于三角网格 3D 查看器），tutorial 的 16 个依赖（glfw、embree、CGAL 等）同样以子模块维护，构建时经 `FETCHCONTENT_SOURCE_DIR_*` 重定向，另有独立的 `build_all_tutorial.bat` 构建官方 tutorial 全部章节，详见操作说明 §14 |
| MinGW-w64 工具链 | 8.5.0（构建 `x86_64-8.5.0-release-win32-seh-rt_v10-rev0`），位于 `tools/mingw64/`（NiXman/MinGW-Builds 发行版二进制，来源与 SHA256 见 `tools/SOURCE.md`）；供 GMP/MPFR 的 autotools 构建，clone 后即可用 |
| GMP | 6.3.0（tarball `gmp-6.3.0.tar.xz`），位于 `third_party/gmp/gmp6.3.0`；autotools 纯 C 项目（MSVC 无法构建），由仓库内 MinGW-w64 gcc 构建，`--disable-assembly` 纯 C 路径（无需 m4/汇编工具） |
| MPFR | 4.2.2（tarball `mpfr-4.2.2.tar.xz`），位于 `third_party/mpfr/mpfr4.2.2`；构建依赖已安装的 GMP |
| CGAL | 6.1.4（tag `v6.1.4`，固定 commit `8155324d`），位于 `third_party/cgal/cgal6.1.4`（`CGAL/cgal`）；header-only，一份检出同时进 `install/cgal` 与 libigl tutorial 的 FETCHCONTENT |
| 许可证 | Boost Software License 1.0；Eigen 主要为 MPL2；OpenMesh 为 3-clause BSD；GTest 为 3-clause BSD；Dear ImGui 为 MIT；GLFW 为 zlib；glad 为 WTFPL（dav1dde/glad 生成代码，libigl 分支未附 LICENSE 文件）；libigl 为 MPL2（copyleft 模块 GPL，仅 tutorial 构建使用）；GMP 为 LGPL-3.0/GPL-2.0 双许可；MPFR 为 LGPL-3.0+；<span style="background-color: #40E0D0;">CGAL 为 LGPL-3.0（核心）+ GPL-3.0（部分附加包）+ 商业双许可，自用无碍，闭源分发须逐包核对许可类别（见操作说明）</span> |

目录约定：`third_party/<库名>/<库名><版本>/`，版本目录本身就是 submodule 路径。目录名仅用于识别版本，权威版本仍由 gitlink 钉死。

<p align="center">
  <img src="./images/TTK_ThirdLibs_仓库结构.png" alt="TTK_ThirdLibs 仓库结构" width="100%">
</p>

<p align="center">仓库结构：上游源码 → 构建脚本 → build/ → install | debug_install → 消费者</p>

## 2. 快速开始

<p align="center">
  <img src="./images/TTK_ThirdLibs_构建流程.png" alt="TTK_ThirdLibs 从拉取到使用" width="100%">
</p>

<p align="center">从拉取源码到在 CMake 中消费的完整流程</p>

### 2.1. 克隆并拉取依赖

```bash
git clone git@github.com:ToraSpencer/TTK_ThirdLibs.git
cd TTK_ThirdLibs
git submodule update --init third_party/boost/boost1.89.0
git submodule update --init third_party/eigen/eigen3.4.0
git submodule update --init third_party/openmesh/openmesh7.0
git submodule update --init third_party/gtest/gtest1.5.0
git submodule update --init third_party/imgui/imgui1.93.0
git submodule update --init third_party/libigl/libigl2.6.4
git submodule update --init third_party/glfw/glfw3.4.0
git submodule update --init third_party/glad/glad-651a4251
git submodule update --init third_party/cgal/cgal6.1.4

cd third_party/boost/boost1.89.0
git submodule update --init --recursive --depth 1 --jobs 8
```

Windows 下可直接双击仓库根目录的 `完整拉取所有第三方库.bat` 完成上述全部拉取步骤：脚本会先做一次全量状态检查，全部就绪时直接退出、不做更新与 checkout；否则同步并递归拉取 7 个库及 libigl tutorial 的 15 个其它依赖库（CGAL 6.1.4 由安装版兼任，含 Boost 的 170 个嵌套子模块），失败自动多轮及逐项重试、清理中断残留，可重复运行；仅在未设置时补齐 `.git/config` 的网络超时项。

克隆后 `third_party/boost/boost1.89.0` 只有空骨架：<span style="background-color: #40E0D0;">Boost 嵌套子模块的初始化状态不会随仓库同步，必须用上面的命令补拉。</span>推荐一次拉取全部 170 个子模块（浅克隆）；只做嵌入式使用时，也可以只拉 `geometry` + `serialization` 的依赖闭包，见[操作说明 §2.3](操作说明.md#23-只拉取依赖闭包可选)。Eigen、OpenMesh、GTest 与 Dear ImGui 都没有嵌套子模块，执行 `git submodule update --init` 后即可直接使用。

### 2.2. 在 CMake 中使用

<p align="center">
  <img src="./images/TTK_ThirdLibs_CMake集成方式.png" alt="两种 CMake 集成方式" width="100%">
</p>

<p align="center">源码集成（方式 A）与预编译集成（方式 B）对比</p>

```cmake
# Boost
set(BOOST_INCLUDE_LIBRARIES geometry serialization)
add_subdirectory(third_party/boost/boost1.89.0 EXCLUDE_FROM_ALL)
target_link_libraries(your_target PRIVATE Boost::geometry Boost::serialization)

# Eigen（可选：跳过其自带测试与文档的配置）
set(BUILD_TESTING OFF CACHE BOOL "" FORCE)
set(EIGEN_BUILD_DOC OFF CACHE BOOL "" FORCE)
# Eigen 的 blas/ 会检测 Fortran 编译器；Visual Studio 生成器下可能长时间卡在 devenv（见注意事项）
set(CMAKE_Fortran_COMPILER NOTFOUND)
add_subdirectory(third_party/eigen/eigen3.4.0 EXCLUDE_FROM_ALL)
target_link_libraries(your_target PRIVATE Eigen3::Eigen)

# OpenMesh（7.0 嵌入式用法：include 与编译定义需手动传播）
set(BUILD_APPS OFF CACHE BOOL "" FORCE)
add_subdirectory(third_party/openmesh/openmesh7.0 EXCLUDE_FROM_ALL)
target_compile_definitions(your_target PRIVATE _USE_MATH_DEFINES NOMINMAX _CRT_SECURE_NO_WARNINGS)
target_include_directories(your_target PRIVATE ${OPENMESH_INCLUDE_DIR})
target_link_libraries(your_target PRIVATE ${OPENMESH_LIBRARIES})

# GTest（third_party/gtest 是包装工程：1.5.0 上游 CMake 无 install 且强制 /MT）
add_subdirectory(third_party/gtest EXCLUDE_FROM_ALL)
target_link_libraries(your_target PRIVATE gtest_main)

# Dear ImGui（third_party/imgui 是包装工程：上游无 CMakeLists 与 install）
add_subdirectory(third_party/imgui EXCLUDE_FROM_ALL)
target_link_libraries(your_target PRIVATE imgui)
```

`Boost::geometry` 要求 C++14；`Boost::serialization` 是需要编译的库（非 header-only）。Eigen 3.4 支持 C++03 及以上，推荐 C++14；`Eigen3::Eigen` 是 INTERFACE 目标，只传播 include 路径，不产生链接产物。OpenMesh 7.0 是需要编译的库（`OpenMeshCore` / `OpenMeshTools`），推荐 C++14；嵌入式模式下它不会传播 include 目录和 `_USE_MATH_DEFINES` / `NOMINMAX`，需按上面的写法手动补齐。GTest 1.5.0 为 C++98 静态库，`gtest_main` 已提供 `main()`。Dear ImGui 1.93.0 需要 C++11 及以上，包装工程按 C++17 编译核心与 Win32 + DX11 后端；`imgui` 为静态库，DX11 后端会自动链接 `d3dcompiler`。以上配置与示例编译均已验证通过（MSVC 2022）。

### 2.3. 预编译与安装

每个库提供一对安装脚本，把 Release / Debug 的 64 位静态库与头文件安装到仓库根的 `install/` 与 `debug_install/`：

| 库 | 脚本（Release / Debug） | 产物 |
|---|---|---|
| Boost 1.89.0 | `third_party/boost/build_release1.89.0.bat` / `build_debug1.89.0.bat` | `include/` + `libs/`（全部可编译静态库 + CMake 配置） |
| Eigen 3.4.0 | `third_party/eigen/build_release3.4.0.bat` / `build_debug3.4.0.bat` | `include/` + 空的 `libs/`（header-only） |
| OpenMesh 7.0 | `third_party/openmesh/build_release7.0.bat` / `build_debug7.0.bat` | `include/` + `libs/`（`OpenMeshCore`、`OpenMeshTools`） |
| GTest 1.5.0 | `third_party/gtest/build_release1.5.0.bat` / `build_debug1.5.0.bat` | `include/` + `libs/`（`gtest`、`gtest_main`） |
| Dear ImGui 1.93.0 | `third_party/imgui/build_release1.93.0.bat` / `build_debug1.93.0.bat` | `include/`（含 `backends/`）+ `libs/imgui.lib` |
| GLFW 3.4.0 | `third_party/glfw/build_release.bat` / `build_debug.bat` | `include/` + `libs/glfw3.lib`（含 CMake 配置） |
| glad (libigl-glad @ 651a4251) | `third_party/glad/build_release.bat` / `build_debug.bat` | `include/`（`glad/` + `KHR/`）+ `libs/glad.lib` |
| libigl 2.6.4 | `third_party/libigl/build_release2.6.4.bat` / `build_debug2.6.4.bat` | `include/`（igl 核心 + opengl/glfw 模块头，含自带 Eigen 5.0.1）+ `libs/`（`igl`、`igl_opengl`、`igl_glfw`，及 FetchContent 构建的 `glad`、`glfw3`；含 CMake 配置） |
| GMP 6.3.0 | `third_party/gmp/build_release6.3.0.bat` / `build_debug6.3.0.bat` | `include/` + `bin/libgmp-10.dll` + `libs/libgmp.dll.a`（MinGW-w64 gcc 构建的 DLL 与 import 库，MSVC 直接链接 import 库，运行时需要 dll 在 PATH 或 exe 同目录） |
| MPFR 4.2.2 | `third_party/mpfr/build_release4.2.2.bat` / `build_debug4.2.2.bat` | `include/` + `bin/libmpfr-*.dll` + `libs/libmpfr.dll.a`（依赖已安装的 GMP DLL） |
| CGAL 6.1.4 | `third_party/cgal/build_release6.1.4.bat` / `build_debug6.1.4.bat` | `include/`（合并后的 CGAL 头）+ `libs/cmake/CGAL`（CMake 配置；header-only，无库文件） |

仓库根目录另有 `build_all_release.bat` / `build_all_debug.bat`，按上表顺序调用十一个库的对应脚本：单个库失败不会中断其余库，全部结束后汇总结果，有失败时以非零退出码返回。此外 `build_all_tutorial.bat` 以 libigl 子模块为源码构建官方 tutorial 全部章节（Release，产物在 `tutorial\libigl_tutorial\bin\Release\`，85 个 exe，构建期不联网），其 15 个其余依赖库只随该构建使用、不进 `install/`（CGAL 6.1.4 由安装版兼任）。新机器首次使用可双击 `setup_and_build_tutorial.bat` 一步到位：检查前提（Git for Windows、CMake、VS2022 的 MSVC x64 工具集）→ 调用 `完整拉取所有第三方库.bat`（双击入口，实际逻辑在 `fetch_all_submodules.bat`）拉齐子模块 → 构建 tutorial；可传数字参数设置 MSVC 编译并行度（默认 2，8 GB 内存机器的上限；内存充裕时如 `setup_and_build_tutorial.bat 8`）。

前置条件：CMake 在 `PATH` 中、安装 Visual Studio 2022、Boost 的全部嵌套子模块已初始化。输出统一为 x64 静态库。产物布局、CMake 用法与限制见 [操作说明.md §10](操作说明.md#10-预编译与安装脚本)。

<span style="background-color: #40E0D0;">`install/<库>` 与 `debug_install/<库>` 仅在对应库成功构建并安装后才会创建。</span>若某个库的目录缺失、或其下没有头文件/库文件，说明该库构建失败——请向上翻看该库脚本打印的 CMake/MSBuild 错误，而不是目录内容。脚本不再预建 `include/`、`libs/`，失败时不会残留误导性的空目录。常见失败原因：CMake 版本过旧或过新、缺少 Visual Studio 2022 的「使用 C++ 的桌面开发」工作负载、对应子模块未完整拉取。

## 3. 注意事项

- <span style="background-color: #40E0D0;">Eigen 官方仓库在 GitLab（`gitlab.com/libeigen/eigen`）。</span>GitHub 上的 `eigen-mirror/eigen` 属第三方镜像，本仓库不作为依赖源。
- <span style="background-color: #40E0D0;">`third_party/eigen/` 下有 3.4.0 与 5.0.1 两个版本并存</span>：3.4.0 是本仓库的安装版本（`install/eigen`，供各工程使用）；5.0.1 仅供 libigl 的 tutorial 构建经 `FETCHCONTENT_SOURCE_DIR_EIGEN` 使用，不进 `install/`。两版头文件前缀同为 `Eigen/`，不要把两套 include 目录同时加进同一个 target。imgui 同理：1.93.0 是安装版本，1.85.0 仅供 libigl 使用（见操作说明 §14.2）。
- Eigen 的 `blas/` 子目录会调用 `check_language(Fortran)`：Visual Studio 生成器下 CMake 通过 `devenv` 编译 `CompilerIdFortran.vfproj` 来识别 Fortran 编译器，<span style="background-color: #40E0D0;">没有 Fortran 工具链的机器上该检测可能长时间不返回</span>。嵌入式用法在 `add_subdirectory` 前写 `set(CMAKE_Fortran_COMPILER NOTFOUND)`，预编译脚本传 `-DCMAKE_Fortran_COMPILER=NOTFOUND`，即可跳过。
- <span style="background-color: #40E0D0;">OpenMesh 7.0 的官方 Git 服务器（RWTH GitLab）当前网络不可达，submodule 指向已校验的 GitLab.com 镜像。</span>镜像 tag 与官方 7.0 发行包逐文件一致；若镜像失效，可切换到同 commit 的其它镜像（见操作说明）。
- OpenMesh 7.0 无法用 win32 线程模型的 MinGW 编译（`mostream.hh` 依赖 `std::mutex`），请使用 MSVC 或 posix 线程版 MinGW。
- <span style="background-color: #40E0D0;">GTest 1.5.0 上游 CMake 没有 install 规则，并把 `/MD` 改写成 `/MT`。</span>本仓库用 `third_party/gtest/CMakeLists.txt` 包装其源码，保持 `/MD` 动态 CRT 并安装为静态库；链接时按配置选择 `install/gtest` 或 `debug_install/gtest`。
- <span style="background-color: #40E0D0;">Dear ImGui 上游没有 CMakeLists，也没有 install 规则。</span>本仓库用 `third_party/imgui/CMakeLists.txt` 把核心与 Win32 + DX11 后端编成单个静态库 `imgui`，安装为 `include/`（含 `backends/`）+ `libs/imgui.lib`；`imgui_demo.cpp` 默认编入，可用 `-DIMGUI_BUILD_DEMO=OFF` 关闭。
- <span style="background-color: #40E0D0;">libigl 2.6.4 上游只为 igl_core 注册 install 规则</span>：`igl::opengl`、`igl::glfw` 模块及其经 FetchContent 构建的 `glad`、`glfw3` 静态库只留在 build 目录。libigl 安装脚本在 install 之后手动补拷这些 .lib 与 `igl/opengl` 头（GLFW 模块头位于其下的 `igl/opengl/glfw`，上游没有独立的 `igl/glfw` 目录），使 `install|debug_install/libigl` 自包含；消费 3D 查看器时直接链接这五个 .lib（`OpenGL32` 系统库除外），<span style="background-color: #40E0D0;">不要与独立安装的 `install|debug_install/{glfw,glad}` 混链</span>。libigl 头自带的 Eigen 5.0.1 与 `install/eigen`（3.4.0）不得混用，同一 target 的 include 目录二选一。
- 更新 Boost 子模块时始终加 `--force`，否则部分 git 版本会误报 `Unable to find current revision`。
- 拉取 Boost 子模块时使用 `--recursive --depth 1`：完整头文件需要全部 170 个子模块，浅克隆足够构建。
- 升级库版本时需同步重命名版本目录，并更新 `.gitmodules` 的 path/section 与 gitlink（见操作说明 §1.1.4）。
- GitHub 访问不稳定时，先按操作说明的「网络不稳定时的处理」配置超时并重试；GitLab 源不受 GitHub 的 `insteadOf` 改写影响。
- 完整操作（离线校验、状态查看、重试脚本、已知问题、新增第三方库、Eigen / OpenMesh / GTest / Dear ImGui 说明）见 [操作说明.md](操作说明.md)。
