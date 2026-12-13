# AI-Env-Shield v4.0.0 · Local AI Proxy Guard & Clash Chain Helper

> **By Plainwork Lab** · [Official GitHub](https://github.com/hx2233dog-crypto/ai-env-shield) · [国内 Pro 授权 (面包多)](https://mbd.pub/o/bread/YZaXlJdubA==) · [Gumroad (Global Pro)](https://8666945880035.gumroad.com/l/pro) · [爱发电主页](https://afdian.com/a/plainwork)  
> Local-First Windows Desktop Utility (Zero Telemetry, Auditable MIT Open-Source)

AI-Env-Shield 是一款面向 **Claude Desktop / Code、Google Antigravity、Gemini、ChatGPT、Cursor** 用户的 Windows 代理环境配置与防漏守护工具。通过「链式独享静态家宽 + 物理网卡级出站断网锁 (Kill Switch) + 浏览器 DoH/WebRTC 组策略锁 + 四层分流」，降低日常使用中的误直连与配置维护成本，同时尽量不影响 Steam、微信、B 站及国内日常访问。

---

## 核心特性 / Key Features

- **独立桌面启动器 (`AI-Env-Shield.exe`)**：原生带图标与版本信息，零外部运行库依赖（无需安装 Python/Node），双击自动提权启动；本地控制接口启用会话级 CSRF Token 与 Origin 校验；若遇 SmartScreen 蓝窗，可直接运行同目录明文批处理 `AI-Env-Shield-Admin.bat` 并核对 `SHA256SUMS.txt`。
- **智能兼容提示**：自动写入专为 **Clash Verge Rev** 优化；若检测到本机正在运行 `v2rayN`、`Clash for Windows` 等其他客户端，会自动给出清晰指引（可一键安装 Clash Verge Rev，或使用「只复制分流脚本」手动参考）。
- **11 国语言纯大白话界面**：自动适配 Windows 系统语言，支持 `简体中文 / 繁體中文 (港澳台) / English / Русский / Deutsch / 日本語 / 한국어 / Español / Français / Português / Tiếng Việt` 实时切换。
- **免费一键连猫 ＋ 写入 Clash 预检弹窗**：Step 1 支持粘贴订阅链接直接唤醒 `clash://` 一键导入；自动检测本机 Clash Verge Rev 状态与真实机场策略组，自动备份旧 `Script.js.bak`，写入后按系统时区给出专属地区避坑指引与免费单次时区对齐。
- **四层分流规则**：
  1. AI 核心（Claude / Antigravity / Google / OpenAI / Cursor + 出口体检）→ `🛡️ AI专用出口`（独享静态家宽）
  2. Steam / Epic / Windows 更新 + 微信 / QQ / B站 / 淘宝 / 支付宝 / 国内 IP (`GEOIP,CN`) → `DIRECT` 宽带直连
  3. 其余海外日常（YouTube / GitHub / X / Steam 商店与社区）→ 第一跳高速机场
- **v4.0.0 工程安全加固**：
  - **严格 SAFE 安全门禁**：出口 IP 纯净度、时区对齐、TUN 在线、Chrome/Edge 组策略、Kill Switch 物理网卡覆盖任一关键项未达标，强制禁止显示 `SAFE` 并列出阻塞明细。
  - **蓝绿原子防火墙刷新**：先新建并验证新规则覆盖全部目标，再清理旧规则；中途异常自动回滚新批规则，避免保护空窗。
  - **原始环境快照与无损恢复**：开启保护前自动备份 Chrome/Edge 原策略与 `tzautoupdate` 原启动类型至 `config/env_snapshot.json`，关闭保护时按原始状态精确还原。
  - **全 HTTPS 4 源容灾体检**：`ipwho.is` → `ipinfo.io` → `api.ip.sb` → `freeipapi.com` 全程 HTTPS，无明文 HTTP 接口。
- **7 步高清脱敏三语图文教程（简 / 繁 / 英）＋ 置顶悬浮对照窗**：含港澳台 / 俄 / 欧 / 拉美 / 东南亚地区避坑与订阅指引。
- **Pro 永久版懒人工具箱（支持离线 RSA 公钥验签 & Gumroad 官方自动发码）**：
  - 右下角红绿灯常驻守护（45 秒巡检 TUN 断线、游戏加速器抢网卡报警、Claude MSIX 新版更新自动补锁）
  - 开机全自动拉起全家桶（开机静默自动拉起小猫咪 TUN ＋ 托盘看家，自带防重启断网死锁兜底）
  - 一键自动匹配并永久锁定全球时区（防止 Windows 重启/换网自动跳回原时区）
  - 多账号情景一键秒切（同步切换 Clash IP + 系统时区）

---

## 快速使用 / Quick Start

1. 下载并完整解压 `ai-env-shield-v4.0.0-win.zip`。
2. 双击 **`AI-Env-Shield.exe`**（或在弹窗中点「是」授予管理员权限）。
3. 跟着界面「🚀 4 步极速上车」或点右侧「📖 图文避坑教程」完成配置并跑出 **`SAFE`**。

### 关于 Windows SmartScreen 蓝窗提示
由于开源独立开发者未购买商业 EV 代码签名证书，首次双击 `AI-Env-Shield.exe` 时 Windows Defender SmartScreen 可能弹出「Windows 已保护你的电脑」：
- 点击 **「更多信息 (More info)」→「仍要运行 (Run anyway)」** 即可；
- 或者直接右键以管理员身份运行同目录的纯明文脚本 **`AI-Env-Shield-Admin.bat`**（100% 开源代码，打开记事本即可逐行审计），并可核对 `SHA256SUMS.txt`。

---

## 网络请求与安全边界声明 / Honest Privacy & Safety Policy

- **零遥测、不上传账密**：本软件无任何埋点、统计或自建后端，你的代理 IP、账号、密码和情景配置仅保存在本机。
- **明确列出全部 3 处本机对外 HTTPS 请求**：
  1. **出口 IP 体检**：点击体检或单次对齐时区时，本机直连公开 HTTPS 接口（`ipwho.is` / `ipinfo.io` / `api.ip.sb` / `freeipapi.com`）获取当前出口归属地与时区。
  2. **版本更新检查**：打开控制台时，向 GitHub 官方公开 API（`api.github.com/repos/hx2233dog-crypto/ai-env-shield/releases/latest`）发起只读查询。
  3. **可选 Pro 授权验真**：仅当你主动输入 Gumroad 激活码时，向 Gumroad 官方 API（`api.gumroad.com/v2/licenses/verify`）验真；离线 RSA 激活码全程无需联网。
- **无「绝对不封号 / 绝对零泄漏」承诺**：任何本地工具都无法保证对抗服务商黑盒风控，也无法替代用户自身的操作规范。请同时守住 3 条底线：① 不跨设备在受限网络直连登录同一个主号；② 不用黑卡/高风险共享虚拟卡付款；③ 使用游戏加速器时务必选「纯进程模式」，严禁开启路由/虚拟网卡模式与 Clash TUN 抢网卡。
- **推广链接透明披露**：软件内部分服务商推荐入口包含官方 Affiliate 推广链接，价格与官网完全一致，用于支持本开源项目持续维护。

---

## License
MIT License — see [LICENSE](LICENSE).
