#requires -Version 5.1
<#
.SYNOPSIS
  AI-Env-Shield 独立置顶悬浮二层教程窗口（TopMost = True）。
  贴屏幕右侧悬浮，方便用户在浏览器登录、购买、配置时实时对照操作，支持随时关闭/合并回主窗口。
#>
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$form = New-Object System.Windows.Forms.Form
$form.Text = 'AI-Env-Shield · 悬浮对照教程'
$form.Size = New-Object System.Drawing.Size(370, 620)
$form.TopMost = $true
$form.BackColor = [System.Drawing.Color]::FromArgb(14, 19, 29)
$form.ForeColor = [System.Drawing.Color]::FromArgb(234, 240, 248)
$form.FormBorderStyle = 'SizableToolWindow'
$form.StartPosition = 'Manual'

$screen = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$form.Location = New-Object System.Drawing.Point(($screen.Right - 385), ($screen.Top + 40))

# 顶部标题与置顶提示
$header = New-Object System.Windows.Forms.Label
$header.Text = "📌 置顶悬浮对照助手（不挡网页 · 可拖可缩放）"
$header.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 9.5, [System.Drawing.FontStyle]::Bold)
$header.ForeColor = [System.Drawing.Color]::FromArgb(16, 185, 129)
$header.Dock = 'Top'
$header.Height = 34
$header.TextAlign = 'MiddleLeft'
$header.Padding = New-Object System.Windows.Forms.Padding(10, 0, 0, 0)
$header.BackColor = [System.Drawing.Color]::FromArgb(20, 27, 42)
$form.Controls.Add($header)

# 底部合并按钮栏
$bottom = New-Object System.Windows.Forms.Panel
$bottom.Dock = 'Bottom'
$bottom.Height = 46
$bottom.BackColor = [System.Drawing.Color]::FromArgb(20, 27, 42)

$btnMerge = New-Object System.Windows.Forms.Button
$btnMerge.Text = '↙ 关闭悬浮窗（合并回主界面）'
$btnMerge.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 9, [System.Drawing.FontStyle]::Bold)
$btnMerge.BackColor = [System.Drawing.Color]::FromArgb(37, 99, 235)
$btnMerge.ForeColor = [System.Drawing.Color]::White
$btnMerge.FlatStyle = 'Flat'
$btnMerge.FlatAppearance.BorderSize = 0
$btnMerge.Size = New-Object System.Drawing.Size(220, 30)
$btnMerge.Location = New-Object System.Drawing.Point(12, 8)
$btnMerge.Add_Click({ $form.Close() })
$bottom.Controls.Add($btnMerge)

$chkTop = New-Object System.Windows.Forms.CheckBox
$chkTop.Text = '始终置顶'
$chkTop.Checked = $true
$chkTop.ForeColor = [System.Drawing.Color]::FromArgb(167, 243, 208)
$chkTop.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 8.5)
$chkTop.Location = New-Object System.Drawing.Point(248, 12)
$chkTop.AutoSize = $true
$chkTop.Add_CheckedChanged({ $form.TopMost = $chkTop.Checked })
$bottom.Controls.Add($chkTop)
$form.Controls.Add($bottom)

# 中间滚动正文
$box = New-Object System.Windows.Forms.RichTextBox
$box.Dock = 'Fill'
$box.ReadOnly = $true
$box.BorderStyle = 'None'
$box.BackColor = [System.Drawing.Color]::FromArgb(14, 19, 29)
$box.ForeColor = [System.Drawing.Color]::FromArgb(215, 226, 242)
$box.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 9.5)
$box.Padding = New-Object System.Windows.Forms.Padding(10)
$box.Text = @"
【第 1 步】买梯子（Just My Socks）
──────────────────────────
· 点主界面「① 点这里去买梯子」→ 国家选 China，选 LA 500。
· 结账填优惠码：JMS9272283，支付宝付款。
· 进后台 Services -> Subscription：
  ★ 只复制第 3 行 (Mihomo / Clash.Meta YAML)！前两行别点！

【第 2 步】装小猫咪 + 导入第 3 个链接
──────────────────────────
· 点主界面「点我自动安装小猫咪」，装完自动打开。
· 左侧「订阅」→ 顶部粘第 3 个链接 → 点导入 → 点亮卡片。
· 左侧「设置」→ 先打开「系统代理」方便买下一步固定 IP。

【第 3 步】买固定住宅 IP（免实名避坑！）
──────────────────────────
推荐 IPRoyal（支付宝/Google Pay）或 Novproxy（微信/支付宝）：
· 选：ISP 代理 -> 专属代理 -> 标准版 -> 1 个/30 天（无限流量）。
· 下面 3 个附加勾全部【不勾】（千万别勾续期换 IP！）。
· ★ 弹出 KYC 身份验证直接关掉！不用扫脸，AI 100% 畅通。
· 复制订单页的「IP:端口:用户名:密码」四件套。

【第 4 步】一键自动配好 Clash（免费）
──────────────────────────
· 回主界面点「自动读取剪贴板」→ 点绿色「一键自动配好 Clash」。
· 弹窗确认绿灯点写入 → ★ 回小猫咪「订阅」点右上角刷新 🔄！

【第 5 步】小猫咪最后 2 个开关
──────────────────────────
· 左侧「代理」（规则模式）：顶部出现「🛡️ AI专用出口」自动锁固定 IP；
  下面原机场分组完全保留，日常看视频照常切高速节点。
· 左侧「设置」：打开「虚拟网卡模式 (TUN)」，关闭「IPv6」。

【第 6 步】拿 100 · SAFE 通关！
──────────────────────────
· 回主界面点顶部绿色「一键上锁防封」→ 重启一次浏览器 →
  点「重新检查」看到左上角亮 100 · SAFE 即大功告成！
· ⚠️ 提醒：打游戏开加速器务必选「纯进程模式」；别用手机国内直连登同号。
"@
$form.Controls.Add($box)
$box.BringToFront()

[void]$form.ShowDialog()
