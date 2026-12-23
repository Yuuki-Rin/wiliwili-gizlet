# wiliwili for Gizlet OS

**开源移植说明**

wiliwili 的原作者是 **xfangfang**，原项目仓库：
<https://github.com/xfangfang/wiliwili>（GPL-3.0）。

本应用是社区为 **Gizlet OS 掌机（Allwinner H700 / RG35XX Pro，640×480）**
制作的**非官方移植版**，与原作者、哔哩哔哩官方均无隶属关系。
移植补丁、构建记录与安装说明随项目提供（见 `patches/gizlet-port.patch`、
`BUILDING.md`、`README.md`）。

## 能做什么

- 使用手机哔哩哔哩客户端**扫码登录**（不需要键盘）
- 浏览推荐、热门、动态、追番、影视、直播等页面
- 播放 **720P / 480P** 视频，支持弹幕、评论、收藏、历史等 wiliwili 既有功能
  （需要文字输入的功能在这台掌机上不可用）
- 针对 640×480 屏幕默认使用 544p 逻辑界面缩放、全屏显示
- 默认 **Switch 键位图标**并交换 A/B、X/Y：实体 A 确认、B 返回

## 操作

| 按键 | 作用 |
| --- | --- |
| 方向键 | 移动焦点、切换列表项 |
| A | 确认、进入、播放/暂停 |
| B | 返回上一页 |
| X | 刷新或切换视图；播放时开关弹幕 |
| Y | 切换标签页或显示信息；播放时开关 OSD |
| L / R | 上一项 / 下一项；播放时快退 / 快进 |
| Start | 播放时打开清晰度选择 |
| Fn / Home（系统） | 退出应用并返回 Gizlet Launcher |

## 适配说明与限制

- **纯软件解码**：H700 的 4×Cortex-A53 跑 720P H.264 软解预期可以，480P 更稳；
  1080P/60 没有做适配，默认也不会选。卡顿时可在播放设置里把清晰度调到 480P。
- **首版没有屏幕键盘**：搜索、评论、发弹幕、密码登录等需要文字输入的功能不可用；
  扫码登录之后可以正常浏览和播放。
- 没有后台音频：Fn 退出即停止播放。
- 仅提供 Gizlet OS / Linux aarch64 包（Runtime 1）。

## 开源许可

- wiliwili 原项目：**GPL-3.0**；本移植的补丁同样以 GPL-3.0 提供。
- 对应源码：上游 wiliwili v1.6.0（commit `88e5876`）+ 本项目的
  `patches/gizlet-port.patch`；构建环境与依赖版本见 `BUILDING.md`。
- 随包携带的第三方库：FFmpeg（LGPL）、libmpv / mpv（GPL 构建）、
  libplacebo（LGPL）、libass、libfontconfig、libharfbuzz、libfribidi、
  libcurl、libssh、libldap、librtmp 等；版权与许可归各上游所有。
- 图标与封面：wiliwili 的 SVG 图标（`resources/svg/cn.xfangfang.wiliwili.svg`，
  GPL-3.0），由 `store/make_cover.py` 组合成 1920×1080 封面。
- Xbox 键位图标字体来自 wiliwili `resources/font/keymap_xbox.ttf`
  （Xbox/PS gamepad font modified from Dean Tersigni 的 Controller Font，freeware）；
  Switch 键位图标 `keymap_switch.ttf` 是本移植基于该字体的字形映射对调得到的。
- 本应用不包含任何视频、音乐或直播内容，内容均通过哔哩哔哩服务在网络中提供。
