# tools 目录来源与校验记录

本目录下的 MinGW-w64 工具链为版本固定的第三方发行版二进制（非源码构建），本文件记录其来源、校验值与复现方法，保证任何机器可独立验证。

## 1. MinGW-w64 工具链（mingw64/）

| 项目 | 值 |
|---|---|
| 发行版 | NiXman / MinGW-Builds-Binaries（MinGW-W64 project） |
| 版本 | gcc 8.5.0，`x86_64-8.5.0-release-win32-seh-rt_v10-rev0` |
| 下载 URL | `https://github.com/niXman/mingw-builds-binaries/releases/download/8.5.0-rt_v10-rev0/x86_64-8.5.0-release-win32-seh-rt_v10-rev0.7z` |
| 压缩包大小 | 59.4 MB（解压后约 566 MB，18595 个文件） |
| SHA256 | `0367136d2fa543e81381a53fcdeda92a0a5b660817dca4cc4d97ca33ec9bdbf5` |
| 解包工具 | 7-Zip 独立命令行 `7zr.exe`（`https://github.com/ip7z/7zip/releases/latest/download/7zr.exe`，SHA256 `e80db2dad715a6c5adabe292d31ed54e11f4e9b99ca349827b50573b175891bc`，仅用于解包，不入库） |

复现方法：

```bash
sha256sum x86_64-8.5.0-release-win32-seh-rt_v10-rev0.7z   # 对照上表
7zr.exe x -y -o<repo>/tools x86_64-8.5.0-release-win32-seh-rt_v10-rev0.7z
./tools/mingw64/bin/gcc.exe --version   # 应输出 8.5.0, x86_64-win32-seh-rev0
```

说明：Git Bash 自带的 GNU tar 与 Windows 自带的 libarchive tar 均无法解压此 7z（LZMA codec 不支持），必须用 7-Zip 系工具。

## 2. GMP 与 MPFR 源码 tarball

两个库以 tarball 形式 vendored（GMP 官方仓库为 Mercurial 且 GitHub 无官方镜像，MPFR 为保持一致同样取 tarball），源码位于 `third_party/gmp/gmp6.3.0/` 与 `third_party/mpfr/mpfr4.2.2/`。

| 文件 | 下载来源 | 大小 | SHA256 |
|---|---|---|---|
| `gmp-6.3.0.tar.xz` | 官方 `https://gmplib.org/download/gmp/gmp-6.3.0.tar.xz`（本环境不可达时用清华 GNU 镜像 `https://mirrors.tuna.tsinghua.edu.cn/gnu/gmp/gmp-6.3.0.tar.xz`，本次实测即由此获取） | 2 094 196 字节 | `a3c2b80201b89e68616f4ad30bc66aee4927c3ce50e33929ca819d5c43538898` |
| `mpfr-4.2.2.tar.xz` | 官方 `https://www.mpfr.org/mpfr-current/mpfr-4.2.2.tar.xz`（mpfr-current 当前重定向到 4.2.2） | 1 505 596 字节 | `b67ba0383ef7e8a8563734e2e889ef5ec3c3b898a01d00fa0a6869ad81c6ce01` |

解压方法：

```bash
mkdir -p third_party/gmp third_party/mpfr
tar -xf gmp-6.3.0.tar.xz   -C third_party/gmp   --one-top-level=gmp6.3.0   --strip-components=1
tar -xf mpfr-4.2.2.tar.xz  -C third_party/mpfr  --one-top-level=mpfr4.2.2  --strip-components=1
```

## 3. 对照验证基准

本仓库工具链入库前与开发者本机既有的 `C:\mingw64`（同版本 8.5.0、同构建 `x86_64-win32-seh-rev0`）做过对照：`gcc --version` 输出一致，编译产物一致。工具链入库后，仓库构建只使用 `tools/mingw64/`，不依赖 `C:\mingw64`。

## 4. GMP configure patch 记录

GMP 6.3.0 的 configure 在 x86_64 主机上存在缺陷：CPU 检测段无条件设置 `SPEED_CYCLECOUNTER_OBJ=x86_64.lo`（cycle counter 仅被 tune 工具引用，libgmp 本身不用），而 ABI 汇总段不像 `CALLING_CONVENTIONS_OBJS` 那样尊重 `--disable-assembly`，导致 `found_asm=yes` 并强制进行 m4 检查——纯 Git for Windows 环境没有 m4，configure 以 "No usable m4 in $PATH" 失败。

本仓库对 vendored 源码树做的最小 patch：给 `SPEED_CYCLECOUNTER_OBJ` 的 ABI 赋值加上与 `CALLING_CONVENTIONS_OBJS` 相同的 `enable_assembly` 判断，`--disable-assembly` 时清空该值，纯 C 构建路径不再需要 m4。patch 点为 `third_party/gmp/gmp6.3.0/configure` 的「Cycle counter, selected according to ABI」段，diff 见 git history；升级 GMP 版本时需重新评估此 patch。
