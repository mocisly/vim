# Vim 的 Windows CMake 构建

本分支用 MSVC 构建独立的 Windows GUI 程序 `vim.exe`。默认直接编译原版 Vim，
不需要 Qt 或额外的运行时 DLL 工程。Vim 的说明和许可证见
[上游 README](upstream/vim/README.md) 与 [LICENSE](upstream/vim/LICENSE)。

## 快速构建

在安装了「使用 C++ 的桌面开发」工作负载和 Windows SDK 的 Visual Studio 2026
开发者 PowerShell 中运行以下命令。VS 2026 预设需要 CMake 4.2 或更高版本。

```powershell
cmake --preset vs2026
cmake --build build/vs2026 --config Release --target vim --parallel 8
ctest --test-dir build/vs2026 -C Release --output-on-failure
.\build\vs2026\Release\vim\vim.exe
```

如需原 `my-fork` 的深色标题栏和 vim-plug，安装 Git 并使用另一套预设。

```powershell
cmake --preset vs2026-fork
cmake --build build/vs2026-fork --config Debug --target vim --parallel 8
ctest --test-dir build/vs2026-fork -C Debug --output-on-failure
```

两套预设均支持 Debug 和 Release。在其他受 CMake 支持的 Visual Studio
环境中，可以用 CMake 3.26 以上版本显式指定生成器，例如
`cmake -S . -B build/vs2022 -G "Visual Studio 17 2022" -A x64`。

| CMake 选项 | 默认值 | 用途 |
| --- | --- | --- |
| `VIM_UPSTREAM_SOURCE_DIR` | `upstream/vim` | 指向带有 `src/` 和 `runtime/` 的完整 Vim 源码目录 |
| `VIM_ENABLE_DARK_TITLE_BAR` | OFF | Windows 使用深色应用主题时，在 GUI 初始化阶段设置标题栏颜色 |
| `VIM_ENABLE_VIM_PLUG` | OFF | 将原分支的 vim-plug 部署到 `runtime/autoload/plug.vim` |
| `VIM_ENABLE_PYTHON3` | ON | 检测 Python 3.8+ 开发文件，找到时使用稳定 ABI 动态加载 `python3.dll` |

两个补丁可单独启用，例如 `cmake --preset vs2026 -DVIM_ENABLE_VIM_PLUG=ON`。
配置选项会进入 CMake 缓存。使用同一个目录切换时显式传入 `OFF` 并重新构建。
测试通过 Ex 模式检查程序启动、运行时位置、终端、通道、Python 编译选项和插件加载。

## 目录与边界

- `upstream/vim/` 保留完整的上游 Git 树，基线由 [upstream/REVISION](upstream/REVISION)
  记录。初始版本是原 `my-fork` 的父提交 `5943c5717`（Vim 9.2.0298）。
- `cmake/VimSource.cmake` 从上游 `src/Make_mvc.mak` 的对象列表读取主程序、
  GUI、xdiff 与 libvterm 的源文件。可选补丁放在 `patches/vim/`，
  只在构建目录的 `patch-work/` 应用，再将结果写到 `vim-source/`。
- `cmake/VimCore.cmake` 定义目标及编译参数。每种配置的 `pathdef.c` 都在构建目录生成。
- `cmake/VimAssets.cmake` 在构建时同步运行时。输出目录的 `vim/runtime/` 是
  自动维护的镜像，额外文件会被移除。个人配置放在 Git 忽略的 `assets/vim/`，
  可选的 `.vim/`、`ctags58/`、`_vimrc` 会复制到程序旁。

## 更新上游

可先用外部检出目录试编，不改动当前快照。

```powershell
cmake --preset vs2026-fork -B build/trial -DVIM_UPSTREAM_SOURCE_DIR=C:/src/vim
cmake --build build/trial --config Release --target vim --parallel 8
ctest --test-dir build/trial -C Release --output-on-failure
```

正式更新时，从官方仓库获取目标提交。已配置 `upstream` 时跳过第一条命令。

```powershell
git remote add upstream https://github.com/vim/vim.git
git fetch upstream master
python tools/update_vim.py upstream/master
git diff --cached --stat -- upstream
```

脚本需要 Python 3 和 Git，接受已获取的分支、标签或提交哈希。它会检查
`upstream/` 是否干净，替换并暂存快照，校验 Git 树哈希，再写入版本记录。
脚本不会提交或推送。更新后重新配置、构建并运行两套预设的测试。
如上游改变了对象清单格式，请调整 `cmake/VimSource.cmake`。
如某个补丁不再适用，配置会指出补丁文件，请在 `patches/vim/` 中更新它。
