# wiliwili for Gizlet OS（RG35XX Pro / Allwinner H700）

第三方哔哩哔哩客户端 [xfangfang/wiliwili](https://github.com/xfangfang/wiliwili) v1.6.0
的 Gizlet OS 适配版（`0.1.5`）。目标是 Allwinner H700、640×480 的掌机
（Gizlet 板级名 `rg35xx-pro`，Anbernic RG35XX Pro）。

**当前状态：0.1.0 已在 RG35XX Pro（Gizlet）真机上正常使用**（用户实测）。
0.1.2 及更早版本会在 wiliwili 内再交换一次 A/B（以及 X/Y），与 2026-12-26 更新后的
Gizlet OS 输入层（gizlet-inputd 统一虚拟 Xbox 360 手柄）叠加成双重交换，两种系统
布局总有一种是反的。**0.1.3 起 wiliwili 不再自己做无条件交换**，输入跟随系统映射与
`GIZLET_SWAP_AB`；提示图标按 `GIZLET_SWAP_AB` 显示实体按键标注。
0.1.4 加上播放期间的 gizlet-power `awake` 租约：播放时不会被系统的空闲计时器息屏或休眠；
暂停、停止、退出、崩溃或断连后自动释放，电源键仍可主动休眠。
0.1.5 适配 Gizlet OS 0.37：0.37 去掉了系统注入的 `SDL_GAMECONTROLLERCONFIG` 并改用标准
xpad 线序，`bin/launch` 现在在缺少该变量时按 `GIZLET_SWAP_AB` 补回虚拟手柄的 SDL 映射
（A/B 跟系统设置，X/Y 按实体标注）；0.36 及更早由系统提供映射，不覆盖。
构建与验证记录见 [BUILDING.md](BUILDING.md)。

**Gizlet Store 页面：** <https://gizlet.io/yuuki-rin/wiliwili>
（2026-12-23 已发布；当前 stable / dev 版本以 `gizlet-publish.py status` 或控制台为准。
可见性：`listed`，仍在等编辑审核收录到 Explore；
当前 3 张截图是临时占位：热门页 ×2 + 4:3 海报，待补真实多页截图后再替换。）

**GitHub 仓库：** <https://github.com/Yuuki-Rin/wiliwili-gizlet>
（独立仓库，不是 fork；只提交源码、补丁、构建脚本、商店元数据，不提交构建产物。
已绑定到 hosted gizlet：推送 main 后，GitHub Actions 的 `build-gizlet` 会在
`ubuntu-24.04-arm` 上构建，并通过 Gizlet 共享的 `hosted-build.yml` 自动上传为下一个
**dev** 构建（`v0.1.5-dev.N`；N 是 Gizlet 的全局构建号，不随版本重置）；**不会自动切 stable**，stable 仍需手动切换或回滚。）

## 从 GitHub Actions 构建

1. 把改动推到 `main`（或合并 PR）。`build-gizlet` 自动构建；成功后 `upload` job 把
   `gizlet-packages` 里的 `.gzl`、商店文件上传为下一个 dev 构建，Gizlet 编号并返回
   `v0.1.5-dev.N`（`upload` job 的日志里能看到 build/tag；也可用 `gizlet-publish.py status`）。
2. 仍可在该次运行页面的 **Artifacts** 下载 `gizlet-packages` zip（内含 `.gzl`）。
   需要手动安装时，按下面的「安装」放进 TF1 的 `GIZLETDATA/apps/`。
3. 确认 dev 版没问题后，手动切 stable（二选一）：
   - 控制台：<https://gizlet.io/account#gizlets> → wiliwili → 选择刚生成的构建设为 stable；
   - 本机：`python ...\gizlet-publish.py stable --build N`（或 `--tag v0.1.5-dev.N`）。
   stable 不会随 push 自动切换；回滚也用 `stable --build <上一个>`。

注意事项：
- 每次 push `main` 都会上传一个新的 dev 构建（每天上限 50 个构建）；PR 和
  `workflow_dispatch` 只构建，不自动上传（upload job 有 `if` 限制）。
- hosted CI 用 GitHub OIDC（`id-token: write`）认证，仓库里不需要放任何 Gizlet 密钥；
  `gizlet.toml` 的 `hosted` 和包 ID 必须保持不变。
- 发新版代码时先把 `gizlet.toml` 的 `version` 升一个（当前是 `0.1.5`），否则一直发布
  旧版本号；这不会改变已注册的包 ID。
- Gizlet Store 页面的可见性仍是 `listed (awaiting editorial approval)`，进入 Explore
  列表要等 Gizlet 编辑审核，不是 GitHub 能控制的。

CI 流程（详见 [`ci/build.sh`](ci/build.sh) 与 [`.github/workflows/build-gizlet.yml`](.github/workflows/build-gizlet.yml)）：
克隆上游 wiliwili 固定 commit `88e5876` 与子模块 → 应用 `patches/gizlet-port.patch` →
安装 `assets/keymap_xbox_swap_ab.ttf` → 源码编译 FFmpeg 7.1.1（最小功能集）、libplacebo 7.360.1、
libmpv 0.41.0 → `cmake`/`ninja` wiliwili（SDL2 + GLES2 + EGL + `GIZLET_PORT`）→
`ci/stage.py` 只打包 Runtime 1 没有的库 → `tools/pack_gzl.py` 生成 `dist/*.gzl`。
不需要本地的编译机信息，全部在 runner 上完成。

## 安装

发布包（约 18.6 MiB，以下为 0.1.5 的产物名；SHA-256 以 GitHub Actions 的该次构建日志为准）：

```
dist/io.github.gizlet-ports.wiliwili-0.1.5-aarch64-unknown-linux-gnu-lite.gzl
```

1. 确认 Gizlet 的 H700 板型选对了：TF1 的 `GIZLETBOOT/dtbs/selection.txt`
   应写 `sun50i-h700-anbernic-rg35xx-pro.dtb`（Gizlet 的 H700 默认 DTB 是
   RG35XX Plus，其他机型需手选）。已经能正常进 Gizlet Launcher 说明这一步大概率已做好。
2. 把 `.gzl` 复制到 TF1 的 **`GIZLETDATA` 分区**（电脑上能直接读写的 exFAT 分区，
   里面有 `apps/`、`shared/`）的 **`apps/`** 目录，插回卡开机，Gizlet 会在后台自动解包
   （有进度徽标）。也可以在设备 root shell / SSH 里执行
   `gizlet install /path/to/io.github.gizlet-ports.wiliwili-0.1.5-aarch64-unknown-linux-gnu-lite.gzl`。
3. 解包完成后在 Launcher 的 Apps（媒体）里打开 **wiliwili**。
4. 第一次使用：先连好 Wi-Fi，进入 wiliwili 的「我的」页 →
   「点击登录」→ 用手机哔哩哔哩客户端扫描屏幕上的二维码。**扫码登录不需要键盘**。
5. 选视频播放即可。默认最高清晰度是 **720P**（软解，低画质模式），480P 更稳。
   按 **Fn/Home** 退出应用，回到 Gizlet Launcher；退出前会保存设置和登录状态。

## 已做的适配

- 用 `SDL2 + GLES2 + EGL` 的桌面构建（`-DPLATFORM_DESKTOP=ON -DUSE_SDL2=ON
  -DUSE_SYSTEM_SDL2=ON -DUSE_GLES2=ON -DUSE_EGL=ON`）；使用 Gizlet Runtime 1 的
  SDL2 2.32.10（KMSDRM + EGL/GLES）和 Mesa Panfrost，而不是原系统的 Xorg/llvmpipe。
- `bin/launch`：动态 AArch64 ELF 启动器。设置 `SDL_VIDEODRIVER=kmsdrm`、
  `SDL_AUDIODRIVER=alsa`、`LD_LIBRARY_PATH=$GIZLET_APP_DIR/lib`，然后 exec
  `$GIZLET_RUNTIME_1/bin/gizlet-run $GIZLET_APP_DIR/bin/wiliwili`。
- 20 个非 Runtime 1 的库随包携带（12.3 MB，strip 后）：libmpv 0.41.0、FFmpeg 7.1.1
  的 libav*/libsw*、libplacebo 7.360.1、libass、harfbuzz、fribidi、fontconfig、
  libcurl 等。Runtime 1 已有的 libc/libstdc++/SDL2/OpenSSL/Mesa/ALSA 等一律不打包。
- 640×480 小屏默认值（`GIZLET_PORT` 编译宏）：逻辑分辨率 960×544（即 wiliwili 的
  544p 界面缩放档，实际按 640 宽缩放到 0.667 倍），全屏默认开启。
- 清晰度默认 720P（quality code 64），横屏/竖屏上限也都是 720P，H.264（AVC）优先，
   `player_low_quality` 低画质解码默认开启；硬件解码关闭（纯软解）。
- **播放时保持唤醒（0.1.4）**：mpv 正在播放时（`MPVCore::disableDimming(true)`）连接
  `/run/gizlet/power.sock`，发一行 `awake` 并保持连接，系统不会因空闲而息屏或休眠。
  暂停、停止、播放结束、退出或崩溃断连时自动释放（租约跟着连接走）；电源键仍由系统
  处理，可以主动休眠。socket 不存在时静默回退。只使用 `awake`，不使用 `screen off`。
- SIGTERM/SIGINT 处理：调用 `brls::Application::quit()` 走正常退出流程，
  退出前再保存一次 `wiliwili_config.json`（Gizlet 的 Fn 退出会先发 SIGTERM，3 秒后 SIGKILL）。
- **A/B、X/Y 键位（0.1.3 起；0.1.5 适配 Gizlet OS 0.37）**：Gizlet OS 的 gizlet-inputd
  统一接管实体手柄，向应用暴露虚拟 Xbox 360 手柄，并通过 `GIZLET_SWAP_AB` 告诉应用系统
  的“交换 A/B 键”设置。0.1.3/0.1.4 依赖 0.36 及更早系统注入的
  `SDL_GAMECONTROLLERCONFIG`（当时系统已按设置映射好 SDL A/B，X/Y 是实体标注）。
  Gizlet OS 0.37 改用标准 xpad 线序并停止注入该变量，`bin/launch` 现在在它缺失时按
  `GIZLET_SWAP_AB` 补回虚拟手柄映射：为 0 时 `a:b1,b:b0,x:b3,y:b2`（实体 A 确认 /
  B 返回），为 1 时 `a:b0,b:b1,x:b3,y:b2`（实体 B 确认 / A 返回）；两种情况下 X、Y 都按
  实体标注（北=X、西=Y）对应。系统已经提供 `SDL_GAMECONTROLLERCONFIG` 时（0.36 及更早）
  保持原样。
  wiliwili 本体仍不做无条件交换：`app_swap_abxy` 恢复上游默认 0（关闭），`KEYMAP` 默认
  恢复为 `xbox`。启动时若存在 `GIZLET_SWAP_AB`，旧配置里保存的 `app_swap_abxy=true`
  会被忽略（强制按系统），“switch” 键位图标会迁移回 “xbox”，设置中的“键位交换”开关
  也会隐藏。
- **键位提示图标**：默认 Xbox 字母图标（键位图标可选 Xbox / PlayStation / 键盘；旧的
  Switch 选项已移除）。`GIZLET_SWAP_AB=0` 时使用上游 `keymap_xbox.ttf`（A 确认 / B 返回）；
  `GIZLET_SWAP_AB=1` 时使用 `keymap_xbox_swap_ab.ttf`——它只对调 A/B 字形，X/Y 不变——
  提示因此显示“B 确认 / A 返回”，与系统实际映射一致。键盘键位图标不受影响。
- 源码补丁见 [`patches/gizlet-port.patch`](patches/gizlet-port.patch)（基于 wiliwili v1.6.0 /
  `88e5876`）：borealis 的 `sdl_ime.cpp`，以及 `config_helper.cpp`、`main.cpp`、
  `setting_activity.cpp`、`mpv_core.cpp` 和新增的 `utils/gizlet_power.hpp` /
  `utils/gizlet_power.cpp`。提示用的新字体是 `assets/keymap_xbox_swap_ab.ttf`，由上游
  `keymap_xbox.ttf` 的 cmap 只交换 `E0E0`/`E0E1` 得到（字形 X/Y 保持不动）。

## 已知限制（首版）

- **纯软件解码**：Gizlet 的 VPU 硬解目前只经 GStreamer（v4l2codecs）提供，mpv 0.41
  没有可用的 V4L2-request 硬解后端。H700 的 4×Cortex-A53 跑 720P H.264 软解预期可以，
  480P 更稳；1080P/60 没做适配，默认也不会选。播放卡顿可把清晰度调到 480P。
- **没有屏幕键盘**：搜索、评论、发弹幕、密码登录等需要文字输入的功能不可用。
  首版只支持扫码登录 + 浏览/播放，不依赖键盘。
- 没有后台音频：Fn 退出就停止播放。只做“播放期间不自动休眠”，不做 `screen off`/锁屏听歌。
- 播放中如果 gizlet-power 服务重启，长连接会断开、租约随之丢失；暂停再播放会重新申请。
- 需要带 gizlet-inputd 的 Gizlet OS（0.36 及以后）：0.36 使用系统注入的
  `SDL_GAMECONTROLLERCONFIG`，0.37 起由 `bin/launch` 按 `GIZLET_SWAP_AB` 补回映射；
  更旧的系统没有这层输入适配，不在支持范围。
- 提示图标只跟随全局 `GIZLET_SWAP_AB`（与 Gizlet Launcher 的提示一致）。在 Controls 里为
  某个手柄打开“独立交换 A/B 键（此手柄）”后，输入会按该手柄设置生效，但应用无法得知
  这个每手柄覆盖，屏幕提示不会随之改变。
- 已发布到 Gizlet Store（<https://gizlet.io/yuuki-rin/wiliwili>，`listed (awaiting editorial approval)`）；
  包 ID `io.github.gizlet-ports.wiliwili` 已注册，不能再改。商店截图仍是临时占位。
- 未做 xdg-open 配置目录打开、DLNA 等桌面附带功能的适配。
- 没有网页版：wiliwili 是原生视频客户端（依赖 mpv 与掌机图形栈），无法在浏览器中运行，
  因此不提供 web 包。

## 目录

```
gizlet.toml                    Gizlet 应用元数据
icon.png                       512×512 图标（由 wiliwili 的 SVG 图标渲染）
launch/launch.c                bin/launch 源代码
patches/gizlet-port.patch      对 wiliwili v1.6.0 的源码补丁
assets/keymap_xbox_swap_ab.ttf GIZLET_SWAP_AB=1 时的提示字体（由 keymap_xbox.ttf 只交换 A/B 字形）
ci/build.sh                    GitHub Actions / 本地 arm64 构建入口
ci/build-deps.sh               编译 FFmpeg / libplacebo / libmpv
ci/build-wiliwili.sh           拉取上游固定 commit、打补丁并编译 wiliwili
ci/stage.py                    按 Runtime 1 白名单组装 stage 并校验依赖闭包
.github/workflows/build-gizlet.yml  ARM64 CI：构建 artifact，并在 push main 时上传 dev 构建
tools/pack_gzl.py              stage → .gzl 打包脚本（Python 3.11+）
dist/…-lite.gzl                可安装包
BUILDING.md                    构建环境、步骤与验证记录
LICENSE                        wiliwili 的 GPL-3.0 许可证
```

## 来源与许可

- wiliwili：<https://github.com/xfangfang/wiliwili>，GPL-3.0。
- 随包库：FFmpeg（LGPL）、mpv/libmpv（GPL 构建）、libplacebo（LGPL）、libass（ISC）、
  libcurl、libssh、libldap、librtmp 等；许可证以各上游为准。
- 本仓库只包含适配脚本与补丁，不包含任何 B 站内容。
