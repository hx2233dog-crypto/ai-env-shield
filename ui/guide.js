// AI-Env-Shield 7-Step Visual Tutorial Renderer (100% Sanitized SVG UI Diagrams, ZH-CN / ZH-TW / EN Auto-Switch)
window.renderVisualGuide = function (lang) {
  const box = document.getElementById('guide-steps-container');
  if (!box) return;
  const isTw = (lang === 'zh-TW' || lang === 'zh-HK');
  const isZh = (lang === 'zh');

  const stepsZh = [
    {
      num: '1',
      title: '第 1 步 · 买第一跳梯子（Just My Socks）并复制第 3 个链接',
      bullets: [
        '在「4 步傻瓜搞定」点「① 点这里去买梯子」（打不开就点下方「官方备用直连」）→ 注册选 China，选 <b>LA 500</b>（每月 500G 不限速）。',
        '结账填优惠码 <code>JMS9272283</code>（永久打折）→ 选支付宝付款。',
        '买完进后台 <b>Services → My Services → Subscription</b>，<b>只复制第 3 行（Mihomo / Clash.Meta）</b>，前两行别点！'
      ],
      svg: `<svg viewBox="0 0 680 185" style="width:100%;max-width:680px;border-radius:10px;background:#0b101b;border:1px solid #243047;">
        <rect x="0" y="0" width="680" height="28" fill="#131c2e"/>
        <circle cx="16" cy="14" r="5" fill="#ef4444"/><circle cx="32" cy="14" r="5" fill="#f59e0b"/><circle cx="48" cy="14" r="5" fill="#10b981"/>
        <text x="68" y="18" fill="#94a3b8" font-size="11" font-family="sans-serif">Just My Socks 后台 · Services → Subscription（优惠码: JMS9272283）</text>
        <text x="18" y="50" fill="#64748b" font-size="11">1. Standard subscription  ✕ 别点这个</text>
        <rect x="18" y="56" width="552" height="22" rx="5" fill="#151d2e" stroke="#26324a"/>
        <text x="28" y="71" fill="#475569" font-size="10" font-family="monospace">https://example-sub.net/getsub.php?service=000000&amp;id=demo</text>
        <text x="18" y="98" fill="#64748b" font-size="11">2. Alternative mirror link  ✕ 别点这个</text>
        <rect x="18" y="104" width="552" height="22" rx="5" fill="#151d2e" stroke="#26324a"/>
        <text x="28" y="119" fill="#475569" font-size="10" font-family="monospace">https://mirror.example.net/getsub.php?service=000000...</text>
        <text x="18" y="146" fill="#10b981" font-size="12" font-weight="bold">3. Mihomo / Clash.Meta YAML subscription   ◀ 就复制这一行！</text>
        <rect x="16" y="152" width="556" height="24" rx="5" fill="#0d2922" stroke="#10b981" stroke-width="2"/>
        <text x="28" y="168" fill="#a7f3d0" font-size="11" font-family="monospace">https://example-sub.net/getsub.php?service=000000&amp;format=clash</text>
        <rect x="582" y="152" width="80" height="24" rx="5" fill="#10b981"/>
        <text x="602" y="168" fill="#052e1f" font-size="11" font-weight="bold">点 Copy</text>
      </svg>`
    },
    {
      num: '2',
      title: '第 2 步 · 一键装好小猫咪（Clash Verge Rev）并导入第 3 个链接',
      bullets: [
        '回到本工具点「⚡ 点我自动安装小猫咪」，装完自动打开（完全不用自己去 GitHub 找安装包）。',
        '在小猫咪点左侧 <b>📄 订阅</b> → 顶部输入框粘贴刚才第 3 个链接 → 点 <b>导入</b> → 点一下新出现的卡片让它变亮。',
        '点左侧 <b>⚙ 设置</b> → 先把 <b>系统代理</b> 打开（这样电脑就能顺畅打开下一步买固定 IP 的网站）。'
      ],
      svg: `<svg viewBox="0 0 680 165" style="width:100%;max-width:680px;border-radius:10px;background:#0b101b;border:1px solid #243047;">
        <rect x="12" y="12" width="112" height="141" rx="8" fill="#131c2e"/>
        <text x="26" y="38" fill="#64748b" font-size="11">🏠 首页</text>
        <text x="26" y="64" fill="#64748b" font-size="11">📶 代理</text>
        <rect x="18" y="76" width="100" height="24" rx="5" fill="#2563eb"/>
        <text x="26" y="92" fill="#ffffff" font-size="11" font-weight="bold">📄 ① 点这里订阅</text>
        <rect x="18" y="110" width="100" height="24" rx="5" fill="#065f46"/>
        <text x="26" y="126" fill="#a7f3d0" font-size="11" font-weight="bold">⚙ ③ 开系统代理</text>
        <rect x="138" y="12" width="530" height="141" rx="8" fill="#131c2e" stroke="#243047"/>
        <text x="154" y="36" fill="#93c5fd" font-size="12" font-weight="bold">② 把刚才复制的第 3 个链接粘进顶部框，点右侧「导入」</text>
        <rect x="154" y="46" width="404" height="28" rx="6" fill="#0b101b" stroke="#3b82f6" stroke-width="1.8"/>
        <text x="166" y="64" fill="#a7f3d0" font-size="11" font-family="monospace">https://example-sub.net/getsub.php?...&amp;format=clash</text>
        <rect x="568" y="46" width="84" height="28" rx="6" fill="#2563eb"/>
        <text x="588" y="64" fill="#ffffff" font-size="12" font-weight="bold">导 入</text>
        <rect x="154" y="88" width="240" height="52" rx="8" fill="#0f2922" stroke="#10b981" stroke-width="2"/>
        <text x="168" y="110" fill="#34d399" font-size="12" font-weight="bold">✓ JMS 订阅卡片（点亮选中）</text>
        <text x="168" y="128" fill="#a7f3d0" font-size="10">已就绪 · 500GB 剩余</text>
        <rect x="410" y="88" width="242" height="52" rx="8" fill="#192338" stroke="#f59e0b"/>
        <text x="424" y="110" fill="#fde68a" font-size="11" font-weight="bold">💡 小贴士：导入后先开系统代理</text>
        <text x="424" y="128" fill="#cbd5e1" font-size="10">开着梯子再去第 3 步买固定 IP 不会卡</text>
      </svg>`
    },
    {
      num: '3',
      title: '第 3 步 · 买独享固定住宅 IP（IPRoyal 首选 / Novproxy 备选）+ 免实名避坑',
      bullets: [
        '<b>IPRoyal（支付宝/Google Pay）</b>：选 <code>ISP 代理 → 专属代理 → 标准版 → 国家优先选美国/日本（原生率更高）或韩国 → 1 个 / 30 天</code>（无限流量）。',
        '<b>3 个附加选项全不勾！</b>（特别是「每次续期换新 IP」千万别勾，换了 IP 容易触发账号复核）。',
        '<b>弹出「身份验证 (KYC)」直接关掉不用扫脸！</b>不做实名只限制银行/政府/邮件端口，用 Claude / Gemini / ChatGPT 100% 畅通。付完款复制订单里的 <code>IP:端口:用户名:密码</code>。'
      ],
      svg: `<svg viewBox="0 0 680 185" style="width:100%;max-width:680px;border-radius:10px;background:#0b101b;border:1px solid #243047;">
        <rect x="14" y="14" width="202" height="60" rx="8" fill="#0f2922" stroke="#10b981" stroke-width="2"/>
        <text x="26" y="36" fill="#34d399" font-size="12" font-weight="bold">✓ ① 选「专属代理 ISP」</text>
        <text x="26" y="56" fill="#a7f3d0" font-size="11">30 天 · 1 个 · 无限流量</text>
        <rect x="228" y="14" width="208" height="60" rx="8" fill="#1f1419" stroke="#ef4444" stroke-dasharray="4"/>
        <text x="240" y="36" fill="#fca5a5" font-size="12" font-weight="bold">✕ 别选：住宅按GB / 机房</text>
        <text x="240" y="56" fill="#94a3b8" font-size="11">IP 天天变或机房段极易封号</text>
        <rect x="448" y="14" width="218" height="60" rx="8" fill="#0f2922" stroke="#10b981" stroke-width="2"/>
        <text x="460" y="36" fill="#34d399" font-size="12" font-weight="bold">✓ ② 欺诈评分选「标准版」</text>
        <text x="460" y="56" fill="#a7f3d0" font-size="11">便宜 35% · 支付宝直接付</text>
        <rect x="14" y="88" width="320" height="82" rx="8" fill="#1f1419" stroke="#ef4444"/>
        <text x="26" y="110" fill="#fca5a5" font-size="12" font-weight="bold">✕ ③ 下面 3 个附加勾全部【不勾】</text>
        <text x="26" y="132" fill="#cbd5e1" font-size="11">☐ 添加额外要求     ☐ 启用多设备访问</text>
        <text x="26" y="152" fill="#fca5a5" font-size="11">☐ 每次续期更换全新 IP（千万别勾！）</text>
        <rect x="348" y="88" width="318" height="82" rx="8" fill="#132036" stroke="#3b82f6" stroke-width="2"/>
        <text x="360" y="110" fill="#93c5fd" font-size="12" font-weight="bold">★ ④ 弹出 KYC 实名直接关掉！不用扫脸</text>
        <text x="360" y="132" fill="#a7f3d0" font-size="11" font-family="monospace">198.51.100.10:12323:demo_u:demo_p</text>
        <text x="360" y="154" fill="#cbd5e1" font-size="10">复制订单页这一整串，直接进入下一步！</text>
      </svg>`
    },
    {
      num: '4',
      title: '第 4 步 · 回到本工具一键自动配好 Clash（完全免费）',
      bullets: [
        '在「4 步傻瓜搞定」第 3 栏，点「📋 自动读取我刚复制的 IP」（或手动填进 4 个框）。',
        '点绿色按钮 <b>⚡ 一键自动配好 Clash（免费）</b> → 弹出检查窗口，确认都是绿灯后点「没问题，帮我写进去」。',
        '<b>关键一步</b>：写完后切回小猫咪 → 点左侧「订阅」→ 点卡片右上角的 <b>刷新图标 🔄</b> 让新规则立刻生效！'
      ],
      svg: `<svg viewBox="0 0 680 140" style="width:100%;max-width:680px;border-radius:10px;background:#0b101b;border:1px solid #243047;">
        <rect x="16" y="16" width="290" height="108" rx="8" fill="#131c2e" stroke="#10b981" stroke-width="2"/>
        <text x="30" y="40" fill="#34d399" font-size="12" font-weight="bold">① AI-Env-Shield 自动写入弹窗</text>
        <text x="30" y="62" fill="#a7f3d0" font-size="11">✅ 静态 IP 格式校验通过</text>
        <text x="30" y="82" fill="#a7f3d0" font-size="11">✅ 已找到 Clash 与你的机场分组</text>
        <rect x="30" y="92" width="160" height="24" rx="5" fill="#059669"/>
        <text x="48" y="108" fill="#ffffff" font-size="11" font-weight="bold">没问题，帮我写进去</text>
        <text x="320" y="74" fill="#3b82f6" font-size="22" font-weight="bold">➜</text>
        <rect x="356" y="16" width="308" height="108" rx="8" fill="#131c2e" stroke="#3b82f6" stroke-width="2"/>
        <text x="370" y="40" fill="#93c5fd" font-size="12" font-weight="bold">② 回小猫咪「订阅」点一下刷新 🔄</text>
        <rect x="370" y="52" width="276" height="58" rx="6" fill="#0f2922" stroke="#10b981"/>
        <text x="384" y="76" fill="#e2e8f0" font-size="12" font-weight="bold">JMS 订阅</text>
        <circle cx="622" cy="72" r="14" fill="#2563eb"/>
        <text x="615" y="77" fill="#ffffff" font-size="13" font-weight="bold">🔄</text>
        <text x="384" y="98" fill="#a7f3d0" font-size="10">点这里刷新一下，🛡️ AI专用出口 就会立刻出现！</text>
      </svg>`
    },
    {
      num: '5',
      title: '第 5 步 · 小猫咪最后 2 个关键开关（开 TUN + 关 IPv6）',
      bullets: [
        '点小猫咪左侧 <b>📶 代理</b>（顶部保持「规则」模式）：最上面会出现 <b>🛡️ AI专用出口</b>（自动选 <b>🏠 独享静态家宽</b> 管 Claude/反重力/Google）；原机场分组完整保留，看视频照常切高速节点！',
        '点小猫咪左侧 <b>⚙ 设置</b>：把 <b>虚拟网卡模式 (TUN)</b> 打开（首次弹服务安装点同意），同时把 <b>IPv6</b> 关掉。'
      ],
      svg: `<svg viewBox="0 0 680 165" style="width:100%;max-width:680px;border-radius:10px;background:#0b101b;border:1px solid #243047;">
        <rect x="14" y="14" width="320" height="137" rx="8" fill="#131c2e" stroke="#3b82f6"/>
        <text x="28" y="36" fill="#93c5fd" font-size="12" font-weight="bold">📶 代理页（顶部选「规则」模式）</text>
        <rect x="28" y="48" width="292" height="42" rx="6" fill="#0f2922" stroke="#10b981" stroke-width="1.8"/>
        <text x="40" y="66" fill="#34d399" font-size="11" font-weight="bold">🛡️ AI专用出口 → 🏠 独享静态家宽</text>
        <text x="40" y="82" fill="#a7f3d0" font-size="10">专门管 Claude / Antigravity / Google</text>
        <rect x="28" y="98" width="292" height="42" rx="6" fill="#192338" stroke="#334155"/>
        <text x="40" y="116" fill="#e2e8f0" font-size="11" font-weight="bold">🚀 原机场分组（完全保留，随便切）</text>
        <text x="40" y="132" fill="#94a3b8" font-size="10">看 YouTube / 刷网页照常走高速节点</text>
        <rect x="348" y="14" width="318" height="137" rx="8" fill="#131c2e" stroke="#10b981" stroke-width="2"/>
        <text x="362" y="36" fill="#34d399" font-size="12" font-weight="bold">⚙ 设置页必须检查的 2 个开关</text>
        <rect x="362" y="48" width="290" height="40" rx="6" fill="#0f2922"/>
        <text x="374" y="72" fill="#e2e8f0" font-size="12" font-weight="bold">虚拟网卡模式 (TUN)</text>
        <rect x="594" y="58" width="46" height="20" rx="10" fill="#10b981"/><circle cx="630" cy="68" r="8" fill="#fff"/>
        <rect x="362" y="98" width="290" height="40" rx="6" fill="#192338"/>
        <text x="374" y="122" fill="#e2e8f0" font-size="12" font-weight="bold">IPv6 开关（必须关掉）</text>
        <rect x="594" y="108" width="46" height="20" rx="10" fill="#475569"/><circle cx="604" cy="118" r="8" fill="#cbd5e1"/>
      </svg>`
    },
    {
      num: '6',
      title: '第 6 步 · 一键上锁防封 → 拿到 100 · SAFE 通关！',
      bullets: [
        '点本工具最顶部绿色按钮 <b>⚡ 一键上锁防封</b>（自动锁死所有 AI 软件直连通道 ＋ 关掉 Chrome/Edge 防漏开关）。',
        '彻底关闭并重新打开一次 Chrome / Edge，再点顶部 <b>重新检查</b>，左上角亮起绿色 <b>100 · SAFE</b> 就大功告成！',
        '<b>最后提醒</b>：打游戏开 UU / 雷神 / 迅游加速器时，<b>一定选「纯进程模式（只加速游戏）」</b>，别开全局模式！'
      ],
      svg: `<svg viewBox="0 0 680 106" style="width:100%;max-width:680px;border-radius:10px;background:#0b101b;border:1px solid #243047;">
        <circle cx="56" cy="53" r="35" fill="none" stroke="#10b981" stroke-width="7"/>
        <text x="56" y="52" text-anchor="middle" fill="#10b981" font-size="20" font-weight="bold">100</text>
        <text x="56" y="68" text-anchor="middle" fill="#34d399" font-size="10" font-weight="bold">SAFE</text>
        <text x="114" y="34" fill="#34d399" font-size="12" font-weight="bold">① 点顶部「⚡ 一键上锁防封」→ 重启一次浏览器</text>
        <text x="114" y="58" fill="#e2e8f0" font-size="12">② 点「重新检查」看到左上角亮 100 · SAFE，环境就 100% 就绪！</text>
        <text x="114" y="84" fill="#fbbf24" font-size="11" font-weight="bold">⚠️ 记住：不要用手机在国内直连登同一个主号；游戏加速器只用「进程模式」！</text>
      </svg>`
    },
    {
      num: '7',
      title: '第 7 步 · 通关后怎么开 AI 会员？（大陆最稳 3 步防封自付法）',
      bullets: [
        '<b>只想免费用</b>：直接点左侧「🎁 免费薅羊毛」或「🌐 AI 官网直达」，Google AI Studio / 魔搭 / Groq / ChatGPT 免费档当下就能用。',
        '<b>要开付费会员（Claude Pro / ChatGPT Plus / Google One）最稳方案</b>：用 <b>美区 Apple ID + 支付宝 Pockyt Shop 买美区礼品卡</b>，直接在 iOS App 内购（比任何野鸡虚拟卡都稳，号 100% 归自己）：<br/>① 支付宝左上角把定位切到美国城市（如旧金山）→ 搜 <code>Pockyt Shop</code>（或打开 <code>shop.pockyt.io</code>）→ 买 <b>App Store &amp; iTunes US</b> 礼品卡（最低 $2 起，建议多充 $1～2 防州税）；<br/>② 打开 iPhone 美区 App Store → 点右上角头像 → <b>Redeem Gift Card</b> 输入 16 位卡密充值；<br/>③ 在美区 Claude / ChatGPT / Google One App 内直接用余额订阅！',
        '<b>绝对避坑</b>：不要买闲鱼共享拼车黑号，也不要把钱充进随时跑路的华人野鸡虚拟信用卡（如已停摆的 WildCard）。'
      ],
      svg: `<svg viewBox="0 0 680 120" style="width:100%;max-width:680px;border-radius:10px;background:#0b101b;border:1px solid #243047;">
        <rect x="14" y="16" width="198" height="88" rx="8" fill="#131c2e" stroke="#3b82f6"/>
        <text x="26" y="40" fill="#93c5fd" font-size="12" font-weight="bold">① 支付宝买美区卡</text>
        <text x="26" y="62" fill="#cbd5e1" font-size="10">定位改美国 → 搜 Pockyt Shop</text>
        <text x="26" y="82" fill="#a7f3d0" font-size="10">支付宝买 Apple US 礼品卡</text>
        <text x="220" y="66" fill="#3b82f6" font-size="18" font-weight="bold">➜</text>
        <rect x="242" y="16" width="198" height="88" rx="8" fill="#131c2e" stroke="#10b981"/>
        <text x="254" y="40" fill="#34d399" font-size="12" font-weight="bold">② 充进美区 Apple ID</text>
        <text x="254" y="62" fill="#cbd5e1" font-size="10">App Store 头像 → Redeem</text>
        <text x="254" y="82" fill="#a7f3d0" font-size="10">账单地址建议免税州 (OR)</text>
        <text x="448" y="66" fill="#10b981" font-size="18" font-weight="bold">➜</text>
        <rect x="470" y="16" width="196" height="88" rx="8" fill="#0f2922" stroke="#10b981" stroke-width="2"/>
        <text x="482" y="40" fill="#34d399" font-size="12" font-weight="bold">③ iOS App 直接内购</text>
        <text x="482" y="62" fill="#e2e8f0" font-size="10">Claude / ChatGPT / Google</text>
        <text x="482" y="82" fill="#fde68a" font-size="10">零封卡 · 100% 独享原号</text>
      </svg>`
    }
  ];

  const stepsTw = [
    {
      num: '1',
      title: '第 1 步 · 準備第一跳節點（香港/赴大陸用戶建議）並複製第 3 個連結',
      bullets: [
        '若你在台灣/海外直連正常可跳過此步；<b>若人在香港（部分網站受限）或赴中國大陸出差</b>，請點「① 購買高速節點」→ 選 <b>LA 500</b>（優惠碼 <code>JMS9272283</code>）。',
        '購買後進後台 <b>Services → My Services → Subscription</b>，<b>只複製第 3 行（Mihomo / Clash.Meta YAML）</b>。'
      ],
      svg: stepsZh[0].svg
    },
    {
      num: '2',
      title: '第 2 步 · 一鍵安裝小貓咪（Clash Verge Rev）並匯入訂閱',
      bullets: [
        '點本工具「⚡ 一鍵自動安裝小貓咪」，裝完自動開啟。',
        '左側 <b>📄 訂閱</b> → 貼上第 3 個連結點 <b>匯入</b> → 點亮卡片 → 左側 <b>⚙ 設定</b> 先打開 <b>系統代理</b>。'
      ],
      svg: stepsZh[1].svg
    },
    {
      num: '3',
      title: '第 3 步 · 購買獨享靜態住宅 IP（香港用戶必看！）',
      bullets: [
        '<b>⚠️ 香港用戶最痛點</b>：香港本土 IP 已被 Claude、OpenAI、Google Gemini 全面封鎖！請在 <b>IPRoyal / Novproxy</b> 選 <code>ISP 專屬靜態住宅 → 美國 / 日本 / 英國 → 1 個 / 30 天</code>（無限流量）。',
        '3 個附加選項全部<b>不勾</b>（切勿勾選續期換 IP）；彈出 <b>KYC 實名視窗直接關閉即可</b>，不影響 AI 使用。複製 <code>IP:端口:帳號:密碼</code>。'
      ],
      svg: stepsZh[2].svg
    },
    {
      num: '4',
      title: '第 4 步 · 回到本工具一鍵自動寫入 Clash（完全免費）',
      bullets: [
        '貼上剛複製的 IP 四件套 → 點綠色 <b>⚡ 一鍵自動配好 Clash（免費）</b> → 確認綠燈後寫入。',
        '<b>關鍵動作</b>：切回小貓咪 → 左側「訂閱」→ 點訂閱卡右上角 <b>重新整理 🔄</b> 讓 <b>🛡️ AI專用出口</b> 立即生效！'
      ],
      svg: stepsZh[3].svg
    },
    {
      num: '5',
      title: '第 5 步 · 小貓咪最後 2 個開關（開 TUN ＋ 關 IPv6）',
      bullets: [
        '左側 <b>📶 代理</b>（規則模式）：頂部 <b>🛡️ AI專用出口</b> 自動走靜態住宅 IP，日常看片/遊戲走原分組或直連互不干擾。',
        '左側 <b>⚙ 設定</b>：打開 <b>虛擬網卡模式 (TUN)</b>，關閉 <b>IPv6</b>。'
      ],
      svg: stepsZh[4].svg
    },
    {
      num: '6',
      title: '第 6 步 · 一鍵上鎖防漏 → 看到 100 · SAFE 即可安心使用',
      bullets: [
        '點最上方綠色 <b>⚡ 一鍵上鎖防封</b> → 關閉並重開一次 Chrome / Edge → 點 <b>重新檢查</b>，左上角亮起 <b>100 · SAFE</b>！',
        '赴大陸出差時，手機切勿用大陸直連登入同一個 Claude / Google 主帳號；遊戲加速器請只用「純進程模式」。'
      ],
      svg: stepsZh[5].svg
    },
    {
      num: '7',
      title: '第 7 步 · 港澳台用戶 AI 訂閱避坑指南',
      bullets: [
        '<b>台灣用戶</b>：可直接使用本地 Visa / Mastercard 付款，赴大陸期間保持本工具 100 · SAFE 即可。',
        '<b>香港用戶（重要）</b>：雖然香港卡支援 Visa/Mastercard，但部分 AI 網頁端（如 Claude）會依帳單地址或發卡地拒付。<b>最穩解方</b>：切換至 <b>美區 / 日區 Apple ID + 官方禮品卡</b>，直接在 iOS App 內購訂閱（完全不挑卡）。',
        '<b>免費白嫖</b>：左側「🎁 免費白嫖」清單（Google AI Studio / Groq / OpenRouter 等）跑通環境後即可免付費直接啟用。'
      ],
      svg: `<svg viewBox="0 0 680 112" style="width:100%;max-width:680px;border-radius:10px;background:#0b101b;border:1px solid #243047;">
        <rect x="14" y="14" width="318" height="84" rx="8" fill="#131c2e" stroke="#f59e0b"/>
        <text x="26" y="38" fill="#fde68a" font-size="12" font-weight="bold">🇭🇰 香港用戶避坑（IP 封鎖區）</text>
        <text x="26" y="60" fill="#cbd5e1" font-size="11">• 靜態 ISP 必選：美國 / 日本 / 英國</text>
        <text x="26" y="80" fill="#a7f3d0" font-size="11">• 網頁刷卡被拒 → 改用美區 Apple ID 內購</text>
        <rect x="348" y="14" width="318" height="84" rx="8" fill="#0f2922" stroke="#10b981"/>
        <text x="360" y="38" fill="#34d399" font-size="12" font-weight="bold">🇹🇼 台灣 / 海外華人</text>
        <text x="360" y="60" fill="#cbd5e1" font-size="11">• 本地卡可正常付費；赴大陸務必全程開鎖</text>
        <text x="360" y="80" fill="#a7f3d0" font-size="11">• 手機切勿在大陸直連登同一個主帳號</text>
      </svg>`
    }
  ];

  const stepsEn = [
    {
      num: '1',
      title: 'Step 1 · Get Your Hop-1 Tunnel (Just My Socks) & Copy Link #3',
      bullets: [
        'Click <b>① Get Tunnel Here</b> (or Backup Mirror if blocked) → Pick <b>LA 500</b> (500GB/mo). Coupon: <code>JMS9272283</code>.',
        'Go to <b>Services → My Services → Subscription</b> and <b>ONLY copy Link #3 (Mihomo / Clash.Meta YAML)</b>.'
      ],
      svg: `<svg viewBox="0 0 680 170" style="width:100%;max-width:680px;border-radius:10px;background:#0b101b;border:1px solid #243047;">
        <text x="18" y="30" fill="#64748b" font-size="11">1. Standard subscription  ✕ Skip</text>
        <rect x="18" y="36" width="552" height="22" rx="5" fill="#151d2e" stroke="#26324a"/>
        <text x="18" y="78" fill="#64748b" font-size="11">2. Mirror link  ✕ Skip</text>
        <rect x="18" y="84" width="552" height="22" rx="5" fill="#151d2e" stroke="#26324a"/>
        <text x="18" y="128" fill="#10b981" font-size="12" font-weight="bold">3. Mihomo / Clash.Meta YAML subscription   ◀ COPY THIS ONE!</text>
        <rect x="16" y="134" width="556" height="24" rx="5" fill="#0d2922" stroke="#10b981" stroke-width="2"/>
        <text x="28" y="150" fill="#a7f3d0" font-size="11" font-family="monospace">https://example-sub.net/getsub.php?service=000000&amp;format=clash</text>
        <rect x="582" y="134" width="80" height="24" rx="5" fill="#10b981"/>
        <text x="605" y="150" fill="#052e1f" font-size="11" font-weight="bold">Copy ✓</text>
      </svg>`
    },
    {
      num: '2',
      title: 'Step 2 · 1-Click Install Clash Verge Rev & Import Link #3',
      bullets: [
        'Click <b>⚡ 1-Click Install Clash</b> in this app—no need to hunt GitHub.',
        'Open Clash → <b>Profiles</b> → paste Link #3 → <b>Import</b> → activate card → turn ON <b>System Proxy</b> in Settings.'
      ],
      svg: `<svg viewBox="0 0 680 140" style="width:100%;max-width:680px;border-radius:10px;background:#0b101b;border:1px solid #243047;">
        <rect x="16" y="16" width="120" height="108" rx="8" fill="#131c2e"/>
        <rect x="24" y="34" width="104" height="24" rx="5" fill="#2563eb"/><text x="34" y="50" fill="#fff" font-size="11" font-weight="bold">① Profiles</text>
        <rect x="24" y="72" width="104" height="24" rx="5" fill="#065f46"/><text x="34" y="88" fill="#a7f3d0" font-size="11" font-weight="bold">③ Settings</text>
        <rect x="150" y="16" width="514" height="108" rx="8" fill="#131c2e"/>
        <text x="166" y="40" fill="#93c5fd" font-size="12" font-weight="bold">② Paste Link #3 here and click Import</text>
        <rect x="166" y="50" width="390" height="26" rx="5" fill="#0b101b" stroke="#3b82f6"/>
        <text x="176" y="67" fill="#a7f3d0" font-size="10" font-family="monospace">https://example-sub.net/getsub.php?...&amp;format=clash</text>
        <rect x="566" y="50" width="82" height="26" rx="5" fill="#2563eb"/><text x="586" y="67" fill="#fff" font-size="11" font-weight="bold">Import</text>
        <text x="166" y="102" fill="#34d399" font-size="11">✓ Then turn ON System Proxy in Settings before Step 3.</text>
      </svg>`
    },
    {
      num: '3',
      title: 'Step 3 · Get 1 Dedicated Static Home IP (IPRoyal / Novproxy) — No ID Needed!',
      bullets: [
        'On <b>IPRoyal</b>: pick <code>ISP Proxies → Dedicated → Standard → US / Japan / UK → 1 IP / 30 Days</code> (unlimited traffic).',
        '<b>Leave all 3 add-ons UNCHECKED</b> (never check "Change IP on renewal").',
        '<b>If KYC / ID verification pops up, just close it!</b> Claude, Gemini & ChatGPT work 100% without KYC. Copy <code>IP:Port:User:Pass</code>.'
      ],
      svg: `<svg viewBox="0 0 680 155" style="width:100%;max-width:680px;border-radius:10px;background:#0b101b;border:1px solid #243047;">
        <rect x="16" y="16" width="312" height="58" rx="8" fill="#0f2922" stroke="#10b981" stroke-width="2"/>
        <text x="28" y="38" fill="#34d399" font-size="12" font-weight="bold">✓ ISP Proxies → Dedicated → Standard</text>
        <text x="28" y="58" fill="#a7f3d0" font-size="11">1 IP · 30 Days · Unlimited Data</text>
        <rect x="344" y="16" width="320" height="58" rx="8" fill="#1f1419" stroke="#ef4444"/>
        <text x="356" y="38" fill="#fca5a5" font-size="12" font-weight="bold">✕ Skip Rotating Residential / Datacenter</text>
        <text x="356" y="58" fill="#94a3b8" font-size="11">Leave all 3 add-on checkboxes empty!</text>
        <rect x="16" y="86" width="648" height="54" rx="8" fill="#132036" stroke="#3b82f6" stroke-width="2"/>
        <text x="28" y="108" fill="#93c5fd" font-size="12" font-weight="bold">★ No KYC / ID Check Needed for AI! Copy your order line:</text>
        <text x="28" y="128" fill="#a7f3d0" font-size="11" font-family="monospace">198.51.100.10:12323:demo_user:demo_pass</text>
      </svg>`
    },
    {
      num: '4',
      title: 'Step 4 · Paste IP Here & Click Green Button to Auto-Setup Clash (Free)',
      bullets: [
        'Paste your IP details in Step 3 of the main tab → click <b>⚡ Auto-Setup Clash (Free)</b> → click <b>Apply Now</b>.',
        'Go back to Clash → <b>Profiles</b> → click the <b>Refresh icon 🔄</b> on your subscription card!'
      ],
      svg: `<svg viewBox="0 0 680 115" style="width:100%;max-width:680px;border-radius:10px;background:#0b101b;border:1px solid #243047;">
        <rect x="16" y="16" width="295" height="82" rx="8" fill="#131c2e" stroke="#10b981" stroke-width="2"/>
        <text x="30" y="42" fill="#34d399" font-size="12" font-weight="bold">① Click "Auto-Setup Clash (Free)"</text>
        <text x="30" y="66" fill="#cbd5e1" font-size="11">Auto-detects your proxy group &amp; saves safely</text>
        <text x="326" y="64" fill="#3b82f6" font-size="22" font-weight="bold">➜</text>
        <rect x="360" y="16" width="304" height="82" rx="8" fill="#131c2e" stroke="#3b82f6" stroke-width="2"/>
        <text x="374" y="42" fill="#93c5fd" font-size="12" font-weight="bold">② Click Refresh 🔄 in Clash Profiles</text>
        <text x="374" y="66" fill="#a7f3d0" font-size="11">Your new 🛡️ AI专用出口 group appears instantly!</text>
      </svg>`
    },
    {
      num: '5',
      title: 'Step 5 · Final 2 Switches in Clash (TUN ON, IPv6 OFF)',
      bullets: [
        'In Clash <b>Proxies</b> (keep Rule mode): <b>🛡️ AI专用出口</b> automatically routes AI through your Static Home IP, while your normal group stays intact.',
        'In Clash <b>Settings</b>: turn <b>TUN Mode ON</b> and turn <b>IPv6 OFF</b>.'
      ],
      svg: `<svg viewBox="0 0 680 120" style="width:100%;max-width:680px;border-radius:10px;background:#0b101b;border:1px solid #243047;">
        <rect x="16" y="16" width="316" height="88" rx="8" fill="#0f2922" stroke="#10b981"/>
        <text x="30" y="42" fill="#34d399" font-size="12" font-weight="bold">Proxies (Rule Mode)</text>
        <text x="30" y="66" fill="#e2e8f0" font-size="11">🛡️ AI专用出口 → 🏠 Static Home IP</text>
        <text x="30" y="88" fill="#94a3b8" font-size="10">Normal group kept for YouTube / web</text>
        <rect x="348" y="16" width="316" height="88" rx="8" fill="#131c2e" stroke="#3b82f6"/>
        <text x="362" y="42" fill="#93c5fd" font-size="12" font-weight="bold">Settings (2 Must-Check Switches)</text>
        <text x="362" y="66" fill="#34d399" font-size="12" font-weight="bold">• TUN Mode: ON ●</text>
        <text x="362" y="88" fill="#fca5a5" font-size="12" font-weight="bold">• IPv6: OFF ○</text>
      </svg>`
    },
    {
      num: '6',
      title: 'Step 6 · Turn On Protection → Hit 100 · SAFE!',
      bullets: [
        'Click the top green button <b>⚡ Turn On Protection</b> → restart Chrome/Edge once → click <b>Check Again</b> → see <b>100 · SAFE</b>!',
        '<b>Reminder</b>: Never log in on your phone from a blocked network; use Process Mode only for game boosters.'
      ],
      svg: `<svg viewBox="0 0 680 96" style="width:100%;max-width:680px;border-radius:10px;background:#0b101b;border:1px solid #243047;">
        <circle cx="52" cy="48" r="32" fill="none" stroke="#10b981" stroke-width="6"/>
        <text x="52" y="47" text-anchor="middle" fill="#10b981" font-size="18" font-weight="bold">100</text>
        <text x="52" y="61" text-anchor="middle" fill="#34d399" font-size="9" font-weight="bold">SAFE</text>
        <text x="108" y="34" fill="#34d399" font-size="12" font-weight="bold">① Click "Turn On Protection" → Restart Browser</text>
        <text x="108" y="56" fill="#e2e8f0" font-size="12">② Click "Check Again" → 100 · SAFE means you are good to go!</text>
        <text x="108" y="78" fill="#fbbf24" font-size="11">⚠️ Tip: Keep game boosters in Process Mode only.</text>
      </svg>`
    },
    {
      num: '7',
      title: 'Step 7 · Global Region & Payment Tips (RU / HK / EU / SEA)',
      bullets: [
        '<b>US / UK / JP / KR / CA / AU</b>: Direct local Visa/Mastercard works natively—just keep 100 · SAFE when traveling to restricted regions.',
        '<b>RU / BY (Sanctioned) &amp; HK (Geo-Blocked)</b>: Local cards are often declined by Stripe/OpenAI/Anthropic. Pick a <b>US or Japan Dedicated ISP</b>, and subscribe via <b>US Apple ID + Official Apple Gift Card (iOS In-App Purchase)</b>—the cleanest way with zero card blocks.',
        '<b>EU (DE / FR / ES)</b>: Pick a <b>US Dedicated ISP</b> to unlock new AI features delayed by EU AI Act / GDPR rollouts.',
        '<b>SEA (VN / ID / TH)</b>: If your local debit card is blocked for international recurring billing, use Apple/Google Play Gift Card in-app purchase.'
      ],
      svg: `<svg viewBox="0 0 680 112" style="width:100%;max-width:680px;border-radius:10px;background:#0b101b;border:1px solid #243047;">
        <rect x="14" y="14" width="210" height="84" rx="8" fill="#1f1419" stroke="#ef4444"/>
        <text x="24" y="36" fill="#fca5a5" font-size="11" font-weight="bold">RU / BY / HK (Blocked)</text>
        <text x="24" y="58" fill="#cbd5e1" font-size="10">Use US/JP Static ISP +</text>
        <text x="24" y="76" fill="#a7f3d0" font-size="10">US Apple ID Gift Card IAP</text>
        <rect x="236" y="14" width="208" height="84" rx="8" fill="#131c2e" stroke="#3b82f6"/>
        <text x="246" y="36" fill="#93c5fd" font-size="11" font-weight="bold">EU (DE / FR / ES)</text>
        <text x="246" y="58" fill="#cbd5e1" font-size="10">Pick US Static ISP to unlock</text>
        <text x="246" y="76" fill="#a7f3d0" font-size="10">EU-delayed AI features early</text>
        <rect x="456" y="14" width="210" height="84" rx="8" fill="#0f2922" stroke="#10b981"/>
        <text x="466" y="36" fill="#34d399" font-size="11" font-weight="bold">Free Tier &amp; SEA</text>
        <text x="466" y="58" fill="#cbd5e1" font-size="10">Try Free AI tab first; use</text>
        <text x="466" y="76" fill="#a7f3d0" font-size="10">App Store IAP if card fails</text>
      </svg>`
    }
  ];

  const steps = isTw ? stepsTw : (isZh ? stepsZh : stepsEn);

  box.innerHTML = steps.map(s => `
    <div style="background:var(--panel-2);border:1px solid var(--border);border-radius:12px;padding:15px;">
      <div style="font-weight:800;font-size:14px;margin-bottom:8px;color:#fff;display:flex;align-items:center;gap:8px;">
        <span class="step-badge" style="margin:0;">${s.num}</span>
        <span>${s.title}</span>
      </div>
      <ul style="margin:0 0 12px;padding-left:20px;font-size:12px;color:#cbd5e1;line-height:1.75;">
        ${s.bullets.map(b => `<li>${b}</li>`).join('')}
      </ul>
      ${s.svg}
    </div>
  `).join('');
};
