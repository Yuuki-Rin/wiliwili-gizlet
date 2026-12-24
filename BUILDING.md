# 构建与验证记录（0.1.2）

## GitHub Actions（免费，公开仓库）

- 仓库：<https://github.com/Yuuki-Rin/wiliwili-gizlet>，默认分支 `main`。
  workflow：`.github/workflows/build-gizlet.yml`，`on: push(main) / pull_request / workflow_dispatch`。
- runner：`ubuntu-24.04-arm`（原生 ARM64，公开仓库免费）。超时 120 分钟，构建产物通过
  `actions/upload-artifact@v4` 上传为 `gizlet-packages`（内含 `dist/*.gzl`）。
- 仓库已绑定到 hosted gizlet：push `main` 时，构建成功后还有 `upload` job 调用
  `gizlet/.github/.github/workflows/hosted-build.yml@latest`（job 权限
  `id-token: write`），自动把 `gizlet-packages` 上传为下一个 **dev** 构建
  `v0.1.2-dev.N`（编号由 Gizlet 分配）。PR 和 `workflow_dispatch` 不会上传。
  **stable 不会自动切**，要手动执行 `gizlet-publish.py stable --build N` 或在控制台切换。
- 入口脚本：`ci/build.sh`，和本地（Linux aarch64）用同一套：
  - `ci/build-deps.sh`：下载（校验 sha256）并构建 FFmpeg 7.1.1 最小功能集、libplacebo 7.360.1、
    libmpv 0.41.0，安装到 `.ci-work/deps`；参数与本文下方手工记录相同。
  - `ci/build-wiliwili.sh`：`git clone` 上游 wiliwili（commit `88e5876bea9502d06f46a8656e3530684d3aaf7d`）
    + 子模块（不初始化 borealis 的 SDL/GLFW 子模块）→ `git apply patches/gizlet-port.patch`
    → 复制 `assets/keymap_switch.ttf` 与 `overlay/resources/i18n/` → cmake/ninja 构建。
  - `ci/stage.py`：复制 `bin/launch`（由 `launch/launch.c` 在 CI 里用 gcc 编译）、
    `bin/wiliwili`、`resources/`、`icon.png`；按 ELF `DT_NEEDED` 闭包只打包 Runtime 1
    没有的 SONAME；拒绝打包 Runtime 1 的 libc/SDL2/EGL/ALSA 等；校验无未解析项。
  - `tools/pack_gzl.py`：生成 `dist/<id>-<version>-<target>-<tier>.gzl`。
- 依赖安装（workflow 中）：apt 安装 build-essential、cmake、ninja-build、pkg-config、patchelf、
  git、curl、xz、zip、python3-venv、python3-jinja2 以及 libssl/libwebp/libfreetype/libjpeg/
  libpng/zlib/libdrm/libgbm/libegl/libgles/libgl/libvulkan/libasound/libudev/libsdl2/libass/
  libharfbuzz/libfribidi/libfontconfig/liblcms2/libcurl/libxml2/libbz2/liblzma 的开发包；
  然后 venv 里 `pip install meson==1.13.1 glad2==2.0.8`。
- 说明：这个仓库**不存放** wiliwili 上游源码，也不提交 `.gzl` 构建产物；对应源码 =
  上游 commit + `patches/gizlet-port.patch` + 本仓库文件。GPL-3.0。
- 2026-12-24 晚绑定 GitHub 仓库 `Yuuki-Rin/wiliwili-gizlet` 到 hosted gizlet
  （`gizlet-publish.py status` 显示 `GitHub: github.com/Yuuki-Rin/wiliwili-gizlet
  (its pushes to the default branch upload dev builds)`）；workflow 增加 `upload` job。

## 构建机

- `127.0.0.1:2222` 的 ARM64 Ubuntu 22.04.5 容器（主机名 `kubuntu`；
  Android 5.10.236 内核，Qualcomm SM7475，8 核 / 15 GB RAM / 32 GB 根分区）。
- 工具：gcc 11.4、cmake 3.22.1、ninja 1.10.1、meson 1.13.1（pip）、
  pkg-config、patchelf、python3 3.10（tomllib 只有本地 Windows 的 Python 3.12 有）。
- 源码在 Windows 侧下载后经 SFTP 上传（编译机访问 GitHub 超时，但 apt 的清华
  ubuntu-ports 镜像可用，无需换源）。

## 依赖

自建并安装到 `/root/wiliwili-build/deps`（前缀）：

1. **FFmpeg 7.1.1**：`--enable-shared --disable-static --disable-programs --disable-doc
   --disable-autodetect --enable-openssl --enable-zlib --disable-everything`，只打开
   wiliwili 需要的解码器/解复用器/解析器/BSF/协议/少量滤镜，H.264/HEVC/AV1/AAC 等。
   注意：原生的 DASH demuxer 因缺 libxml2 被禁用（本版用不到 MPD，B 站 DASH 走 mov/fMP4）。
2. **libplacebo 7.360.1**：meson，`-Dvulkan=disabled -Dshaderc=disabled
   -Dglslang=disabled -Dd3d11=disabled -Ddemos=false -Dtests=false -Dlcms=disabled`，
   需要 pip 的 glad2 和 libvulkan-dev 头文件（只编译 vulkan stubs 用）。
3. **mpv 0.41.0（libmpv）**：meson，`-Dlibmpv=true -Dcplayer=false -Dmanpage-build=disabled
   -Dlua=disabled -Dgpl=true -Degl=enabled -Dgl=enabled -Dplain-gl=enabled -Dx11=disabled
   -Dwayland=disabled -Dvulkan=disabled -Ddrm=disabled -Dgbm=disabled -Dalsa=enabled
   -Dpulse=disabled -Djack=disabled -Dpipewire=disabled -Dsndio=disabled
   -Dx11-clipboard=disabled -Dlibarchive=disabled -Duchardet=disabled -Dvapoursynth=disabled
   -Djavascript=disabled -Dlcms2=disabled -Dlibbluray=disabled -Ddvdnav=disabled -Dcdda=disabled
   -Drubberband=disabled -Dzimg=disabled -Dshaderc=disabled -Dspirv-cross=disabled
   -Dlibavdevice=disabled -Ddvbin=disabled -Dvdpau=disabled -Dvaapi=disabled
   -Dcuda-hwaccel=disabled -Dcuda-interop=disabled -Dcplugins=disabled -Dzlib=enabled
   -Dbuild-date=false`。
   `sndio`、`x11-clipboard` 是确认构建后补关的（不然 libmpv 还会拖 libsndio/X11）。
4. 系统 apt 开发包只用来取头文件：libssl-dev、libwebp-dev、libSDL2-dev、libass-dev、
   libharfbuzz-dev、libfribidi-dev、libfontconfig-dev 等。链接时用 Ubuntu 22.04 的
   系统库来满足 Runtime 1 会提供的部分（glibc 2.35 → 设备上 2.43，向前兼容）。

## wiliwili

- 源：xfangfang/wiliwili `yoga` v1.6.0（commit `88e5876…`）+ 子模块（borealis、cpr、
  OpenCC、lunasvg 等）。borealis 的 `library/lib/extern/SDL`、`glfw` 子模块没有初始化
  （使用系统 SDL2，不需要）。
- 配置：

```
cmake -S <wiliwili> -B build -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DPLATFORM_DESKTOP=ON -DUSE_SDL2=ON -DUSE_SYSTEM_SDL2=ON -DUSE_GLES2=ON -DUSE_EGL=ON \
  -DUSE_SYSTEM_CURL=ON -DINSTALL=OFF -DBRLS_UNITY_BUILD=ON -DCMAKE_UNITY_BUILD_BATCH_SIZE=16 \
  -DCMAKE_PREFIX_PATH=<deps> -DCMAKE_BUILD_RPATH=<deps>/lib -DCMAKE_CXX_FLAGS=-DGIZLET_PORT
```

  `USE_SYSTEM_CURL=ON` 用的是 Ubuntu 的 libcurl 7.81（openssl 后端）；它被当作非
  Runtime 1 库随包携带。
- 补丁：见 `patches/gizlet-port.patch`。
- `bin/launch`：`gcc -O2 -s -Wall -Wextra -o bin/launch launch/launch.c`（动态 AArch64 PIE）。

## 打包

1. `make_stage.py`（在编译机上）：
   - 复制 `build/wiliwili/wiliwili` 到 `stage/bin/`，`strip --strip-unneeded`；
   - 复制 `resources/`（12 MB 未压缩）和 `icon.png`；
   - 从 `ldd` 的 NEEDED 闭包算出所有 Runtime 1 没有的 soname，复制真实文件到 `stage/lib/`，
     逐个 strip（共 20 个库，12.3 MB）。closure 明细：
     libass.so.9 libavcodec.so.61 libavfilter.so.10 libavformat.so.61 libavutil.so.59
     libcurl.so.4 libfontconfig.so.1 libfribidi.so.0 libgraphite2.so.3 libharfbuzz.so.0
     liblber-2.5.so.0 libldap-2.5.so.0 libmpv.so.2 libplacebo.so.360 librtmp.so.1
     libsasl2.so.2 libssh.so.4 libswresample.so.5 libswscale.so.8 libuuid.so.1
   - 校验：stage 内所有库/可执行文件的 NEEDED 都落在 closure 或 Runtime 1 白名单里。
2. stage 里文件共 336 个、33 MB；tar.gz 19.1 MB（含 `resources/font/keymap_switch.ttf` 和
   加了 `keymap.switch` 标签的 7 个 i18n JSON）。
3. 把 stage 拷回 Windows 后执行：

```
python tools/pack_gzl.py <stage> dist
```

   得到 `dist/io.github.gizlet-ports.wiliwili-0.1.2-aarch64-unknown-linux-gnu-lite.gzl`
   （19,244,159 字节；压缩后 18.3 MiB），内含 `manifest.json`（schema 3、kind app）、
   `CHECKSUMS`（337 条，覆盖 manifest + 336 个文件，全部校验通过）与文件。

## 已验证

- ELF：`bin/wiliwili`、`bin/launch` 均为 AArch64 PIE，glibc 符号上限 2.34（Runtime 1
  是 glibc 2.43），GLIBCXX 上限 3.4.30。
- 依赖闭包无未解析项；zip 测试通过、无符号链接、无 ZIP64、`bin/*` 755、其余 644。
- 在编译机上用 `Xvfb :99 -screen 0 640x480x24` + `SDL_VIDEODRIVER=x11`
  + `LIBGL_ALWAYS_SOFTWARE=1`（llvmpipe，OpenGL ES 3.2）跑 `stage/bin/wiliwili -d`：
  启动到简体中文主界面（侧栏含 推荐/热门/直播/追番/影视），有配置写入；
  `timeout --preserve-status -s TERM` 发送 SIGTERM 后**退出码 0**，日志出现
  `Exiting... / mainLoop done`，并保存了 `wiliwili_config.json`。
  期间唯一报错是 Google Analytics 埋点连接超时（无网络/GitHub 不通，属正常）。
- 全屏默认已确认：默认 `fullscreen` 为 1（修补 CMake Release 未定义 NDEBUG 导致的桌面默认值 0）。
- **真机 0.1.0（用户实测）**：RG35XX Pro 上的 Gizlet 可以正常安装并使用；
  用户反馈界面提示“A 确定 / B 返回”，但实体 Nintendo 标注的 BAYX 布局下实际是按 B 确认、
  A 返回——即 SDL 按位置得到的 A/B 与实体按键标注相反。0.1.1 在 `GIZLET_PORT` 下把
  `app_swap_abxy` 默认设为 1（borealis `setSwapInputKeys(true)`，同时交换 X/Y），
  让逻辑 A/B 对应实体标注的 A/B。若设备用的是 Xbox 布局，可在 wiliwili 设置里关掉“键位交换”。
- **0.1.1 真机反馈：仍不行。** 原因：`HintLabel` 在 `isSwapInputKeys()` 为真时也会把提示
  字形映射从 `a→E0E0` 换成 `a→E0E1`（原本是为 PS 手柄等准备的），Xbox 字体里
  `E0E1` 显示为 “B”。于是 0.1.1 变成提示“B 确定”、实体 A 键却能确认，仍然对不上。
- **0.1.2（Switch 键位图标）**：从 `keymap_xbox.ttf` 生成 `keymap_switch.ttf`——把 cmap 里
  `E0E0↔E0E1`、`E0E2↔E0E3` 对调（即字形 A/B、X/Y 对调），并把 font name 改为
  “switch keymap Regular”。`config_helper.cpp`：
  `KEYMAP` 选项列表加 `"switch"`（Gizlet 下 defaultOption=3，默认图标字符串为 `"switch"`），
  加载 `BRLS_ASSET("font/keymap_switch.ttf")` 分支。`setting_activity.cpp` 的键位图标
  selector 加 `"wiliwili/setting/app/others/keymap/switch"_i18n` 标签；
  7 个语言 JSON 的 `setting/app/others/keymap/switch` = "Switch"。
  这样在 `app_swap_abxy=1` 时，提示用交换后的 `E0E1` 映射，而 Switch 字体把它画成 A，
  显示“A 确定 / B 返回”，实体 A（右）确认、B（下）返回。
- 0.1.2 包已重新校验：338 个 ZIP 条目、337 条 CHECKSUMS 全部通过、335→336 个
  stage 文件、包含 `resources/font/keymap_switch.ttf`（10,692 字节）和 7 份更新后的 i18n；
  Xvfb 下再次冒烟（启动到 zh-Hans 界面、SIGTERM 退出码 0）。

## 未验证 / 下一步

- **0.1.2 真机复测**：0.1.0 已由用户在 RG35XX Pro 上确认“可以正常使用”，
  0.1.1 反馈键位仍相反；0.1.2 新增 Switch 键位图标后还没有真机复测。
  装好后确认 wiliwili「设置 → 其他设置 → 键位图标」选择 **Switch**（新装默认），
  且“键位交换”为开；应当实体 A 确认、B 返回。
- 0.1.0 已由真机验证：能安装、进入界面；其余项目（播放流畅度、Fn 退出）待用户更详细信息。
- 有了 Runtime 1 v0.33.0 的 `gizlet-runtime-1.sqfs`（108,658,688 字节，
  `https://gizlet.io/assets/releases/v0.33.0/runtime/gizlet-runtime-1.sqfs`）可做实际
  Runtime 库的 `ld-linux --list` 校验；本轮上传时 SSH 中断，尚未完成。
- 若真机出现 SDL KMSDRM 初始化失败，备选是运行 Gizlet 的 `runtime-westonpack`
  （Weston + XWayland）并改用 GLFW 桌面构建；目前先走原生 SDL2 KMSDRM。
- 商店素材、Windows/macOS 包、硬解（v4l2-request 补丁）都未做。
