# 构建与验证记录

## GitHub Actions（免费，公开仓库）

- 仓库：<https://github.com/Yuuki-Rin/wiliwili-gizlet>，默认分支 `main`。
  workflow：`.github/workflows/build-gizlet.yml`，`on: push(main) / pull_request / workflow_dispatch`。
- runner：`ubuntu-24.04-arm`（原生 ARM64，公开仓库免费）。超时 120 分钟，构建产物通过
  `actions/upload-artifact@v4` 上传为 `gizlet-packages`（内含 `dist/*.gzl`）。
- 仓库已绑定到 hosted gizlet：push `main` 时，构建成功后还有 `upload` job 调用
  `gizlet/.github/.github/workflows/hosted-build.yml@latest`（job 权限
  `id-token: write`），自动把 `gizlet-packages` 上传为下一个 **dev** 构建
  `v0.1.5-dev.N`（N 由 Gizlet 分配，是该 gizlet 的全局构建号，不随版本重置）。
  PR 和 `workflow_dispatch` 不会上传。
  **stable 不会自动切**，要手动执行 `gizlet-publish.py stable --build N` 或在控制台切换。
- 入口脚本：`ci/build.sh`，和本地（Linux aarch64）用同一套：
  - `ci/build-deps.sh`：下载（校验 sha256）并构建 FFmpeg 7.1.1 最小功能集、libplacebo 7.360.1、
    libmpv 0.41.0，安装到 `.ci-work/deps`；参数与本文下方手工记录相同。
  - `ci/build-wiliwili.sh`：`git clone` 上游 wiliwili（commit `88e5876bea9502d06f46a8656e3530684d3aaf7d`）
    + 子模块（不初始化 borealis 的 SDL/GLFW 子模块）→ `git apply patches/gizlet-port.patch`
    → 安装 `assets/keymap_xbox_swap_ab.ttf` → cmake/ninja 构建。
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

## 0.1.5 Gizlet OS 0.37 输入映射适配（当前）

- 现象（0.37 真机）：不管系统“交换 A/B 键”开关，wiliwili 都是实体 B 确认、A 返回；
  开关为 1 时提示（B 确认）与实际一致，为 0 时提示（A 确认）与实际相反。
- 根因：`gizlet/os` `v0.37.0`（`8785357`，`feat(inputd): emit standard Linux xpad
  Xbox 360 wire codes and drop SDL_GAMECONTROLLERCONFIG override (#409)`）起，虚拟手柄
  改成标准 xpad 线序（b0=物理南、b1=物理东、b2=物理西、b3=物理北），并且启动器不再
  注入 `SDL_GAMECONTROLLERCONFIG`；全局 A/B 交换只通过 `GIZLET_SWAP_AB` 告知应用。
  SDL 默认映射下 A=south（实体 B）、B=east（实体 A）、X=west（实体 Y）、Y=north（实体 X），
  所以实际总是“实体 B 确认”，X/Y 也和实体标注相反。
- 修法：不改 wiliwili 的逻辑映射和提示字体，在 `bin/launch`（`launch/launch.c`）里检测
  `SDL_GAMECONTROLLERCONFIG`：如果不存在且 `GIZLET_SWAP_AB` 存在，就给虚拟手柄的两个
  GUID（`030081b85e0400008e02000010010000`、`030000005e0400008e02000010010000`）注入
  完整映射：`GIZLET_SWAP_AB=0` → `a:b1,b:b0,x:b3,y:b2`；`=1` →
  `a:b0,b:b1,x:b3,y:b2`。其余按键/摇杆/扳机沿用 0.36 的映射尾部。0.36 及更早系统已
  注入映射（或没有 `GIZLET_SWAP_AB`）时 launch 不覆盖。
- 结果：0.37 下开关 0 = 实体 A 确认 / B 返回，1 = 实体 B 确认 / A 返回；X=物理北键、
  Y=物理西键。提示字体仍按 `GIZLET_SWAP_AB` 选（1 时 `keymap_xbox_swap_ab.ttf`）。
- 验证（2026-12-29，本地 aarch64 测试机）：`launch/launch.c` 用 `-O2 -s -Wall -Wextra`
  编译无告警；用假的 `GIZLET_RUNTIME_1/bin/gizlet-run` 跑了四种情况（0.37 的
  `GIZLET_SWAP_AB=0`、`=1`，已有 `SDL_GAMECONTROLLERCONFIG` 不覆盖，无 `GIZLET_SWAP_AB`
  不设置）全部通过，两种映射都包含 CRC 与零 CRC 两个虚拟手柄 GUID。测试机的 SDL2
  `SDL_GameControllerMappingForGUID` 也能解析并返回注入的两条映射。复用已编好的
  wiliwili 二进制重新 stage+pack（10 秒），`scripts/dev.sh test` 通过（340 个条目，
  manifest version 0.1.5）。wiliwili 本体源码未变；GitHub Actions 的正式构建/上传见
  run 结果。

## 0.1.4 播放期间保持唤醒

- 现象：视频/音频一直“挂着”播放、长时间没有按键时，Gizlet 的空闲计时器仍会息屏并休眠。
  原因：Gizlet OS 的 `gizlet-power` 不会自动检测应用的播放状态，也不跟随 SDL 的
  screen saver 调用；应用需要在播放期间通过 `/run/gizlet/power.sock` 持有租约。
  协议见 gizlet/os `0b8f608` 的 `services/power/lease.h` 与 `launcher/README.md`。
- 实现：新增 `wiliwili/include/utils/gizlet_power.hpp` 和
  `wiliwili/source/utils/gizlet_power.cpp`（都收在 `GIZLET_PORT` 下）。
  `MPVCore::disableDimming(bool)` 本来就在 `video_playing`（mpv `core-idle` 取反）变化和
  退出时被调用；现在 Gizlet 构建下同时调用 `gizlet_power::setAwake(disable)`：播放时连接
  `$GIZLET_POWER_SOCKET`（默认 `/run/gizlet/power.sock`），发 `awake\n` 并保持 fd；
  暂停、停止、结束或退出时发 `release\n` 并关闭。进程退出/崩溃时 socket 关闭，
  gizlet-power 自动释放租约。socket 不存在时静默回退到正常空闲计时。
  socket 用 `MSG_NOSIGNAL` 发送（gizlet-power 重启不会以 SIGPIPE 杀掉 wiliwili），
  `FD_CLOEXEC`；用 `std::mutex` 保护，重复调用幂等。
- 范围：只发 `awake`：不自动息屏/休眠、屏幕保持亮，电源键仍由系统处理、可以主动休眠。
  不发送 `screen off`，不做锁屏/后台听歌（当前 wiliwili 没有后台音频）。
- 已知边角：播放中如果 gizlet-power 服务重启，长连接断开、租约丢失；暂停再播放会重新申请。
- 验证（2026-12-26）：GitHub Actions PR #2 的 `build-gizlet`（run `51902296498`，
  `pull_request`，只构建不上传）build job 成功（4m02s），upload job 按 `if` 跳过。
  artifact `gizlet-packages` 内是
  `io.github.gizlet-ports.wiliwili-0.1.4-aarch64-unknown-linux-gnu-lite.gzl`，19,492,577 字节，
  sha256 `5e2365c0bf5fd2b044ab8337f38e008159d11bc682a252568945b98781cc6cb2`；
  338 个 zip 条目、337 条 CHECKSUMS 全部通过；manifest schema 3，version 0.1.4。
  解出的 `bin/wiliwili` 里能搜到 `gizlet-power: holding awake lease while playing`、
  `gizlet-power: released awake lease`、`/run/gizlet/power.sock` 和 `awake\n`，确认新代码
  进入了包。补丁在干净的 `88e5876` 上 `git apply --check` 通过并做了反向/正向往返校验；
  `check-project.py .` 0 error / 1 warning（无 web 包，README 已说明）。
  协议的运行时行为尚未真机验证（见“未验证 / 下一步”）。

## 0.1.3 键位布局修复

- 根因：Gizlet OS 在 2026-12-26 输入层更新（`gizlet/os@0b8f608`，`feat(inputd): unified
  virtual Xbox 360 gamepad bus, BT/USB drivers & per-controller UI (#389)`）后，
  `gizlet-inputd` 统一接管实体手柄并导出按系统“交换 A/B 键”处理过的
  `SDL_GAMECONTROLLERCONFIG`（以及 `GIZLET_SWAP_AB`）。0.1.2 的 `GIZLET_PORT` 又默认
  `app_swap_abxy=1`、键位图标默认 `switch`（A/B、X/Y 都换），等于在系统映射上再交换
  一次——两种系统布局总有一种是反的。参考：<https://github.com/gizlet/os/commit/0b8f608>。
- 输入：删除 `APP_SWAP_ABXY` 默认 1 的覆盖（恢复上游默认 0），删除 `KEYMAP` 默认下标 3
  （恢复 0 = xbox）。Gizlet 启动（存在 `GIZLET_SWAP_AB`）时，把配置里保存的
  `app_swap_abxy=true` 强制改为 false，`keymap="switch"` 迁移为 `"xbox"`；设置页的
  “键位交换”开关在这种环境下隐藏。`KEYMAP` 选项列表恢复为上游的 Xbox/PlayStation/键盘。
- 提示：`GIZLET_SWAP_AB=1`（系统已交换 A/B）时，xbox 图标使用新字体
  `keymap_xbox_swap_ab.ttf`：只对调 cmap 的 `E0E0`/`E0E1`（A/B），`E0E2`/`E0E3`（X/Y）
  不动，所以提示显示“B 确认 / A 返回”；为 0 时继续用上游 `keymap_xbox.ttf`。
  Borealis 的 `Hint::getKeyIcon` 与 wiliwili `HintLabel` 都走同一套 cmap，无需改它们，
  也不打开 `swapInputKeys`（避免再次交换输入）。键盘键位图标不受影响。
- 清理：删除为旧 bug 生成的 `assets/keymap_switch.ttf`、`overlay/resources/i18n/` 的
  7 份 i18n 和 setting 里的 Switch 选项；`ci/build-wiliwili.sh` 现在只安装
  `assets/keymap_xbox_swap_ab.ttf`；`ci/stage.py` 校验新字体存在。
- 限制：每手柄的“独立交换 A/B 键（此手柄）”由 inputd 在写虚拟手柄前交换，应用看不到，
  提示只按全局 `GIZLET_SWAP_AB`（与 Gizlet Launcher 自身提示同一口径）；输入本身正常。
  需要带 gizlet-inputd 的新 Gizlet OS。
- 验证（2026-12-26）：GitHub Actions PR #1 的 `build-gizlet`（run `51897775234`，
  `pull_request`，只构建不上传）build job 成功（3m01s），upload job 按 `if` 跳过。
  下载 artifact `gizlet-packages` 检查：
  `io.github.gizlet-ports.wiliwili-0.1.3-aarch64-unknown-linux-gnu-lite.gzl`，19,495,242 字节，
  sha256 `127774a74edf6b0b8a79152c4020d91bcb21858177802f1bb695572b23da96bc`；
  338 个 zip 条目、337 条 CHECKSUMS 全部通过；manifest schema 3，version 0.1.3；
  `resources/font/keymap_xbox_swap_ab.ttf` 在包内且与 `assets/` 中的文件字节一致，
  `keymap_switch.ttf` 已不在包内，i18n 里也没有了 switch 键位标签。
  补丁在干净的 `88e5876`（borealis 子模块 `5f08b28`）上 `git apply --check` 通过；
  把新补丁反向应用回上游、再正向应用后四个目标文件哈希一致。
  新字体的 cmap 用 fontTools 校验为 `E0E0→B`、`E0E1→A`、`E0E2→X`、`E0E3→Y`，并渲染确认。
  `check-project.py .`：0 error / 1 warning（无 web 包，README 已说明无法在浏览器运行）。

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

1. `make_stage.py`：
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
- 在本地 ARM64 环境用 `Xvfb :99 -screen 0 640x480x24` + `SDL_VIDEODRIVER=x11`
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

- **0.1.4 真机复测**：0.1.0 已由用户在 RG35XX Pro 上确认“可以正常使用”；0.1.1/0.1.2
  的按键问题已定位为与系统映射的双重交换，0.1.3 改为跟随系统，但 0.1.3/0.1.4 都还没在
  真机确认。装到已更新 Gizlet OS 的 RG35XX Pro 后：
  - 在系统 设置 → 控制（Controls）里分别测“交换 A/B 键”关/开，以及 per-controller
    “独立交换 A/B 键（此手柄）”：确认/返回、屏幕提示、X/Y。
  - 播放视频/音频并超过 `sleep_after`（默认电池 300 秒）不自动息屏/休眠；暂停后恢复计时；
    电源键仍可主动休眠；杀掉应用后不残留 `awake` 租约。
- 0.1.0 已由真机验证：能安装、进入界面；其余项目（播放流畅度、Fn 退出）待用户更详细信息。
- 有了 Runtime 1 v0.33.0 的 `gizlet-runtime-1.sqfs`（108,658,688 字节，
  `https://gizlet.io/assets/releases/v0.33.0/runtime/gizlet-runtime-1.sqfs`）可做实际
  Runtime 库的 `ld-linux --list` 校验；本轮上传时 SSH 中断，尚未完成。
- 若真机出现 SDL KMSDRM 初始化失败，备选是运行 Gizlet 的 `runtime-westonpack`
  （Weston + XWayland）并改用 GLFW 桌面构建；目前先走原生 SDL2 KMSDRM。
- 商店素材、Windows/macOS 包、硬解（v4l2-request 补丁）都未做。
