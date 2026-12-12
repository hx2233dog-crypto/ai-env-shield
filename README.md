# AI-Env-Shield v3.9.0 · Zero-Leak AI Desktop Guard

> **By Plainwork Lab** · [Official GitHub](https://github.com/hx2233dog-crypto/ai-env-shield) · [国内 Pro 授权 (面包多)](https://mbd.pub/o/bread/YZaXlJdubA==) · [Gumroad (Global Pro)](https://8666945880035.gumroad.com/l/pro) · [爱发电主页](https://afdian.com/a/plainwork)  
> Pure Local Windows Desktop Utility (Zero Telemetry, 100% Auditable MIT Open-Source)

AI-Env-Shield 是一款专为 **Claude Desktop / Code、Google Antigravity、Gemini、ChatGPT、Cursor** 打造的 Windows 零泄漏本地守护工具。通过「链式独享静态家宽 + 物理网卡级硬断网锁 (Kill Switch) + 浏览器 DoH/WebRTC 官方策略锁 + 零碍事四层无感分流」，把本机网络泄漏压到最低，同时绝不拖慢 Steam、微信、B 站或日常上网。

---

## 核心特性 / Key Features

- **独立桌面守护舱 (`AI-Env-Shield.exe`)**：原生带盾牌图标与版本信息，零外部运行库依赖（无需安装 Python/Node），双击自动提权启动；内置轻量 GitHub 新版本检测提醒；若遇 SmartScreen 蓝窗或 360/火绒拦截，可直接双击透明 1 行明文批处理 `启动工具-遇蓝窗点这个.bat` 零黑盒运行，并支持核对 `SHA256SUMS.txt`。
- **智能兼容提示**：自动写入专为 **Clash Verge Rev** 优化；若检测到本机正在运行 `v2rayN`、`Clash for Windows` 等其他客户端，会自动给出清晰指引（可一键安装 Clash Verge Rev，或使用「只复制分流脚本」手动参考）。
- **11 国语言纯大白话界面**：自动适配 Windows 系统语言，支持 `简体中文 / 繁體中文 (港澳台) / English / Русский / Deutsch / 日本語 / 한국어 / Español / Français / Português / Tiếng Việt` 实时切换。
- **免费一键连猫 ＋ 写入 Clash 预检弹窗**：Step 1 支持粘贴订阅链接直接唤醒 `clash://` 一键导入；自动检测本机 Clash Verge Rev 状态与真实机场策略组，自动备份旧 `Script.js.bak`，写入后按系统时区给出专属地区避坑指引与免费单次时区对齐。
- **零碍事四层无感分流**：
  1. AI 核心（Claude / Antigravity / Google / OpenAI / Cursor + 出口体检）→ `🛡️ AI专用出口`（独享静态家宽）
  2. Steam / Epic / Windows 更新 + 微信 / QQ / B站 / 淘宝 / 支付宝 / 国内 IP (`GEOIP,CN`) → `DIRECT` 宽带满速直连（不卡 `0 bps`、不耗 1 字节机场流量）
  3. 其余海外日常（YouTube / GitHub / X / Steam 商店与社区）→ 第一跳高速机场
- **4 源自动容灾体检**：`ipwho.is` → `ip-api.com` → `ipinfo.io` → `api.ip.sb` 自动切换，杜绝单源 `429` 误扣分。
- **7 步高清脱敏三语图文教程（简 / 繁 / 英）＋ 置顶悬浮对照窗**：含港澳台 / 俄 / 欧 / 拉美 / 东南亚地区避坑与订阅指引。
- **Pro 永久版懒人工具箱（支持离线 RSA 公钥验签 & Gumroad 官方自动发码）**：
  - 右下角红绿灯常驻守护（45 秒巡检 TUN 断线、游戏加速器抢网卡报警、Claude MSIX 新版更新自动补锁）
  - 开机全自动拉起全家桶（开机静默自动拉起小猫咪 TUN ＋ 托盘看家，自带防重启断网死锁兜底）
  - 一键自动匹配并永久锁定全球时区（防止 Windows 重启/换网自动跳回原时区）
  - 多账号情景一键秒切（同步切换 Clash IP + 系统时区）

---

## 快速使用 / Quick Start

1. 下载并完整解压 `ai-env-shield-v3.6.0-win.zip`。
2. 双击 **`AI-Env-Shield.exe`**（或在弹窗中点「是」授予管理员权限）。
3. 跟着界面「🚀 4 步傻瓜搞定」或点右侧「📖 看图照做教程」3 分钟跑出 **`100 · SAFE`**。

### 关于 Windows SmartScreen 蓝窗提示
由于开源独立开发者未购买昂贵的商业 EV 代码签名证书，首次双击 `AI-Env-Shield.exe` 时 Windows Defender SmartScreen 可能弹出「Windows 已保护你的电脑」：
- 点击 **「更多信息 (More info)」→「仍要运行 (Run anyway)」** 即可；
- 或者直接右键以管理员身份运行同目录的纯明文脚本 **`AI-Env-Shield-Admin.bat`**（100% 开源代码，打开记事本即可逐行审计），并可核对 `SHA256SUMS.txt`。

---

## 安全与隐私边界声明 / Honest Safety Policy

- **100% 纯本地离线**：本软件绝不向任何外部服务器上传你的代理 IP、账号密码或本地数据（仅在点击体检时本机查询出口归属地）。
- **无 100% 永不封号神话**：任何工具都不能对抗官方黑盒风控。请同时守住 3 条底线：① 不跨设备在受限网络直连登录同一个主号；② 不用黑卡/高风险共享虚拟卡付款；③ 使用游戏加速器时务必选「纯进程模式」，严禁开启路由/虚拟网卡模式与 Clash TUN 抢网卡。
- **推广链接透明披露**：软件内部分服务商推荐入口包含官方 Affiliate 推广链接，价格与官网完全一致，用于支持本开源项目持续维护。

---

## License
MIT License — see [LICENSE](LICENSE).
