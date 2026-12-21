# SZ Storm — снежные бури и выбросы в Сталзон, сервер EU
# Бури:    (Discord отключён) 1) Discord: канал #eruption-eu официального сервера STALZONE, подписанный на твой сервер,
#             читается твоим ботом (сообщения «Snowstorm started / ended»);
#          2) lunar-zone.com /web-api/snowstorm/status (если заработает);
#          3) прогноз от последней известной бури (буря ~30 мин 40 с, между бурями ~70,5 мин).
# Выбросы: lunar-zone.com (данные игры) + szmap.ru + Discord, шанс по формуле szmap.ru.
# Аргументы: -tray (свёрнутым в трей), -once (статус в консоль), -shot <png> [-open] (снимок окна)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Security
# Чёткость на мониторах с масштабом 125–200%: рисуем в настоящем разрешении экрана
if (-not ('SZDpi' -as [type])) { Add-Type -Name SZDpi -Namespace '' -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();' -ErrorAction SilentlyContinue }
try { [void][SZDpi]::SetProcessDPIAware() } catch {}
[System.Windows.Forms.Application]::EnableVisualStyles()
$Sc = 1.0
try { $gtmp = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero); $Sc = $gtmp.DpiX / 96.0; $gtmp.Dispose() } catch {}
function S([double]$v) { [int][math]::Round($v * $Sc) }

# Всплывающее уведомление: карточка в правом нижнем углу, не забирает фокус у игры
if (-not ('SZToast2' -as [type])) {
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;

public class SZToast2 : Form {
    [System.Runtime.InteropServices.DllImport("dwmapi.dll")]
    static extern int DwmSetWindowAttribute(IntPtr h, int a, ref int v, int s);
    const int LW = 330, LH = 86;   // логический размер (96 dpi)
    float sc = 1f;
    string title = "", body = "";
    Color accent = Color.DeepSkyBlue;
    int kind = 0, life = 0, phase = 0, targetLeft = 0;
    Timer timer;
    bool hover = false, closeHover = false;
    public event EventHandler BodyClick;                       // клик мимо крестика
    static readonly Rectangle CloseBox = new Rectangle(LW - 38, 6, 32, 32);   // кнопка «закрыть»
    bool InClose(Point p) { Rectangle z = new Rectangle(CloseBox.X - 4, 0, LW - CloseBox.X + 4, CloseBox.Bottom + 4); return z.Contains((int)(p.X / sc), (int)(p.Y / sc)); }
    protected override void OnMouseMove(MouseEventArgs e) {
        base.OnMouseMove(e);
        bool c = InClose(e.Location); if (c != closeHover) { closeHover = c; Invalidate(); }
    }
    protected override void OnMouseClick(MouseEventArgs e) {
        base.OnMouseClick(e);
        if (e.Button != MouseButtons.Left || phase == 2) return;
        bool close = InClose(e.Location);
        Dismiss();
        if (!close && BodyClick != null) BodyClick(this, EventArgs.Empty);
    }

    public SZToast2() {
        FormBorderStyle = FormBorderStyle.None;
        ShowInTaskbar = false; TopMost = true; StartPosition = FormStartPosition.Manual;
        using (Graphics g0 = Graphics.FromHwnd(IntPtr.Zero)) sc = g0.DpiX / 96f;
        Size = new Size((int)Math.Round(LW * sc), (int)Math.Round(LH * sc));
        BackColor = Color.FromArgb(12, 19, 32);
        DoubleBuffered = true; Opacity = 0; Cursor = Cursors.Hand;
        timer = new Timer(); timer.Interval = 15; timer.Tick += Step;
        MouseEnter += (s, e) => hover = true;
        MouseLeave += (s, e) => { hover = false; closeHover = false; Invalidate(); };
    }
    protected override bool ShowWithoutActivation { get { return true; } }
    protected override void OnHandleCreated(EventArgs e) {
        base.OnHandleCreated(e);
        try {
            int round = 2; DwmSetWindowAttribute(Handle, 33, ref round, 4);        // гладкие скругления Windows 11
            int dark = 1; DwmSetWindowAttribute(Handle, 20, ref dark, 4);
        } catch { }
    }
    void SetBorder() {
        try { int c = accent.R | (accent.G << 8) | (accent.B << 16); DwmSetWindowAttribute(Handle, 34, ref c, 4); } catch { }
    }
    protected override CreateParams CreateParams {
        get { CreateParams cp = base.CreateParams; cp.ExStyle |= 0x08000000 | 0x00000080 | 0x00000008; return cp; }
    }
    static GraphicsPath Round(RectangleF r, float rad) {
        GraphicsPath p = new GraphicsPath(); float d = rad * 2;
        p.AddArc(r.X, r.Y, d, d, 180, 90); p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
        p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90); p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
        p.CloseFigure(); return p;
    }
    public void Pop(string t, string b, Color a, int k, int seconds) {
        title = t; body = b; accent = a; kind = k; life = seconds * 1000 / 15; phase = 0;
        Rectangle wa = Screen.PrimaryScreen.WorkingArea;
        int m = (int)Math.Round(16 * sc);
        targetLeft = wa.Right - Width - m;
        Top = wa.Bottom - Height - m;
        if (!Visible) { Left = wa.Right; Opacity = 0; }
        if (!Visible) Show();
        SetBorder();
        SetWindowPosTop();
        Invalidate(); timer.Start();
    }
    void SetWindowPosTop() { TopMost = false; TopMost = true; }
    public void Dismiss() { phase = 2; timer.Start(); }
    void Step(object s, EventArgs e) {
        if (phase == 0) {
            int dx = Math.Max((int)Math.Ceiling(2 * sc), (Left - targetLeft) / 4);
            Left = Math.Max(targetLeft, Left - dx);
            Opacity = Math.Min(0.97, Opacity + 0.09);
            if (Left <= targetLeft && Opacity >= 0.97) phase = 1;
        } else if (phase == 1) {
            if (!hover) life--;
            if (life <= 0) phase = 2;
        } else {
            Opacity = Math.Max(0, Opacity - 0.06);
            Left += (int)Math.Ceiling(3 * sc);
            if (Opacity <= 0) { timer.Stop(); Hide(); }
        }
    }
    protected override void OnPaint(PaintEventArgs e) {
        Graphics g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.ClearTypeGridFit;
        g.ScaleTransform(sc, sc);
        int Width = LW, Height = LH;
        RectangleF r = new RectangleF(0, 0, Width, Height);
        using (LinearGradientBrush bg = new LinearGradientBrush(r, Color.FromArgb(20, 32, 52), Color.FromArgb(9, 14, 25), 90f)) g.FillRectangle(bg, r);
        using (GraphicsPath glowP = new GraphicsPath()) {
            glowP.AddEllipse(-40, -40, 150, 150);
            using (PathGradientBrush pg = new PathGradientBrush(glowP)) {
                pg.CenterColor = Color.FromArgb(70, accent); pg.SurroundColors = new Color[] { Color.FromArgb(0, accent) };
                g.FillPath(pg, glowP);
            }
        }

        // значок
        float cx = 40, cy = Height / 2f, R = 22;
        using (SolidBrush cb = new SolidBrush(Color.FromArgb(55, accent))) g.FillEllipse(cb, cx - R, cy - R, R * 2, R * 2);
        using (Pen ip = new Pen(accent, 2.2f)) {
            ip.StartCap = LineCap.Round; ip.EndCap = LineCap.Round;
            if (kind == 0) { // снежинка
                for (int i = 0; i < 6; i++) {
                    double a = Math.PI / 3 * i;
                    float x2 = cx + (float)(Math.Cos(a) * 13), y2 = cy + (float)(Math.Sin(a) * 13);
                    g.DrawLine(ip, cx, cy, x2, y2);
                    float mx = cx + (float)(Math.Cos(a) * 8), my = cy + (float)(Math.Sin(a) * 8);
                    g.DrawLine(ip, mx, my, mx + (float)(Math.Cos(a + 0.8) * 4.5), my + (float)(Math.Sin(a + 0.8) * 4.5));
                    g.DrawLine(ip, mx, my, mx + (float)(Math.Cos(a - 0.8) * 4.5), my + (float)(Math.Sin(a - 0.8) * 4.5));
                }
            } else if (kind == 1) { // радиация
                using (SolidBrush rb = new SolidBrush(accent)) {
                    g.FillEllipse(rb, cx - 3.5f, cy - 3.5f, 7, 7);
                    for (int i = 0; i < 3; i++) g.FillPie(rb, cx - 14, cy - 14, 28, 28, -90 + 120 * i - 30, 60);
                }
                using (SolidBrush hb = new SolidBrush(Color.FromArgb(40, 28, 44))) g.FillEllipse(hb, cx - 6, cy - 6, 12, 12);
                using (SolidBrush rb = new SolidBrush(accent)) g.FillEllipse(rb, cx - 3.5f, cy - 3.5f, 7, 7);
            } else { // колокольчик/инфо
                g.DrawLine(ip, cx, cy - 3, cx, cy + 9);
                using (SolidBrush db = new SolidBrush(accent)) g.FillEllipse(db, cx - 2.2f, cy - 11, 4.4f, 4.4f);
            }
        }
        using (Font tf = new Font("Segoe UI Semibold", 14f, FontStyle.Regular, GraphicsUnit.Pixel))
        using (Font bf = new Font("Segoe UI", 12f, FontStyle.Regular, GraphicsUnit.Pixel))
        using (SolidBrush tb = new SolidBrush(Color.FromArgb(240, 246, 252)))
        using (SolidBrush mb = new SolidBrush(Color.FromArgb(160, 176, 200))) {
            g.DrawString(title, tf, tb, new RectangleF(74, 14, Width - 118, 22));
            g.DrawString(body, bf, mb, new RectangleF(74, 38, Width - 90, Height - 42));
        }
        if (closeHover) using (GraphicsPath cp = Round(CloseBox, 8)) using (SolidBrush ch = new SolidBrush(Color.FromArgb(60, 200, 220, 245))) g.FillPath(ch, cp);
        using (Pen xp = new Pen(closeHover ? Color.White : Color.FromArgb(210, 175, 192, 215), 2f)) {
            xp.StartCap = LineCap.Round; xp.EndCap = LineCap.Round;
            float mx = CloseBox.X + CloseBox.Width / 2f, my = CloseBox.Y + CloseBox.Height / 2f, q = 6.5f;
            g.DrawLine(xp, mx - q, my - q, mx + q, my + q); g.DrawLine(xp, mx + q, my - q, mx - q, my + q);
        }
    }
}
'@
}

$ErrorActionPreference = 'Stop'
$OnceMode = $args -contains '-once'
$TrayMode = $args -contains '-tray'
$ShotIdx  = [array]::IndexOf($args, '-shot')

# ---------- один экземпляр ----------
if (-not $OnceMode -and $ShotIdx -lt 0) {
    $createdNew = $false
    $script:Mutex = New-Object System.Threading.Mutex($true, 'Local\SZStormNotifier', [ref]$createdNew)
    $script:ShowEvent = New-Object System.Threading.EventWaitHandle($false, 'AutoReset', 'Local\SZStormShow')
    if (-not $createdNew) { [void]$script:ShowEvent.Set(); return }
} else {
    $script:ShowEvent = New-Object System.Threading.EventWaitHandle($false, 'AutoReset')
}

$ScriptDir    = Split-Path -Parent $MyInvocation.MyCommand.Path
$SettingsPath = Join-Path $ScriptDir 'settings.json'
$AppVersion = '1.3.1'

# Выброс (как в SZ_CONFIG на szmap.ru)
$EmissionDuration = 240
$SafeThreshold    = 8760
$CycleLength      = 14160
$MaintThreshold   = 14400
# Буря (по данным lunar-zone.com)
$StormDur    = 1840          # 20 с подготовка + 30 мин + 20 с затухание
$StormGap    = 4230          # 70–71 мин от конца до следующего начала
$StormMaxAge = 8 * 3600      # дольше прогноз от точки отсчёта не строим — накопится ошибка
$SeasonApi = 'https://api.github.com/repositories/1503670807/contents/season.json'   # даты зимнего события: бури включаются и выключаются без обновления
$StormEventStart = [double]([DateTimeOffset]'2026-12-09T00:00:00Z').ToUnixTimeMilliseconds()
$StormEventEnd = [double]([DateTimeOffset]'2027-02-04T00:00:00Z').ToUnixTimeMilliseconds()   # по патчу 09.12.2026: бури до 3 февраля
$StormAfterEr = 300          # первая буря начинается через ~3–6 мин после конца выброса (наблюдение: 18:29:46 → 18:35:04)

# ---------- настройки ----------
$Settings = [ordered]@{
    Threshold = 70; StormLead = 5; Sound = $true; HintShown = $false
    LastEnd = $null; LastStart = $null; StormAnchor = $null; StormAnchorSrc = $null; StormLastEnd = $null
    VolStorm = 50; VolEmis = 50; AutoUpdate = $true
    StormFrom = $null; StormUntil = $null; SeasonOn = $null
}
if (Test-Path $SettingsPath) {
    try {
        $s = Get-Content $SettingsPath -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($k in @($Settings.Keys)) { if ($null -ne $s.$k) { $Settings[$k] = $s.$k } }
    } catch {}
}
function Save-Settings { try { $Settings | ConvertTo-Json | Set-Content -Path $SettingsPath -Encoding UTF8 } catch {} }

# Токен бота хранится зашифрованным (DPAPI, расшифровать может только этот пользователь Windows)
function Protect-Text([string]$t) { if (-not $t) { return $null }; [Convert]::ToBase64String([Security.Cryptography.ProtectedData]::Protect([Text.Encoding]::UTF8.GetBytes($t), $null, 'CurrentUser')) }
function Unprotect-Text([string]$t) { if (-not $t) { return $null }; try { [Text.Encoding]::UTF8.GetString([Security.Cryptography.ProtectedData]::Unprotect([Convert]::FromBase64String($t), $null, 'CurrentUser')) } catch { $null } }

# ---------- утилиты ----------
function Get-Chance([double]$c) {
    $T = 600; $r = $SafeThreshold; $n = $CycleLength
    if ($c -ge $n - $T) { return 100 }
    if ($c -ge $r)      { return [int][math]::Round($T / ($n - $c) * 100) }
    if ($c -gt $r - $T) { return [int][math]::Round(($c + $T - $r) / ($n - $r) * 100) }
    return 0
}
function Format-Short([double]$sec) {
    $sec = [math]::Max(0, [int]$sec)
    $h = [int][math]::Floor($sec / 3600); $m = [int][math]::Floor(($sec % 3600) / 60); $s = $sec % 60
    if ($h) { return "$h ч $m мин" }
    if ($m) { return "$m мин" }
    return "$s сек"
}
function ConvertTo-Ms($v) {
    if ($null -eq $v -or "$v" -eq '') { return $null }
    if ($v -is [datetime]) { return [double]([DateTimeOffset]$v.ToUniversalTime()).ToUnixTimeMilliseconds() }
    $n = 0.0
    if ([double]::TryParse("$v", [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$n)) { if ($n -lt 1e10) { return $n * 1000 } else { return $n } }
    try { return [double][DateTimeOffset]::Parse("$v", [Globalization.CultureInfo]::InvariantCulture).ToUnixTimeMilliseconds() } catch { return $null }
}
$script:ClockOffset = 0.0     # насколько часы ПК отстают от сервера (мс); учитываем, если больше 30 с
$script:DebugShift = 0.0
$ShiftIdx = [array]::IndexOf($args, '-shift'); if ($ShiftIdx -ge 0) { $script:DebugShift = [double]$args[$ShiftIdx + 1] * 60000 }
function Get-NowMs { [double][DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() + $script:ClockOffset + $script:DebugShift }
# время показываем по часам ПК, чтобы совпадало с часами на панели задач
function Format-Local([double]$ms) { [DateTimeOffset]::FromUnixTimeMilliseconds([int64]($ms - $script:ClockOffset)).LocalDateTime.ToString('HH:mm') }
function Clamp01([double]$x) { [math]::Min(1.0, [math]::Max(0.0, $x)) }
function Get-First { foreach ($a in $args) { if ($null -ne $a -and "$a" -ne '') { return $a } }; return $null }

# ---------- загрузка (в фоне) ----------
$FetchScript = {
    param($token, $channel, $season)
    $res = @{ Season = $null; Lunar = $null; Szmap = $null; Storm = $null; LunarOk = $false; SzmapOk = $false; StormOk = $false
              Discord = $null; DiscordOk = $false; DiscordErr = $null }
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}
    $h = @{ 'User-Agent' = 'SZStormNotifier/3.0'; 'Accept' = 'application/json' }
    try {
        $j = Invoke-RestMethod -Uri 'https://lunar-zone.com/web-api/stalcraft/emission.php?region=eu' -TimeoutSec 10 -Headers $h
        if ($j.success -and $j.data) { $res.Lunar = $j.data; $res.LunarOk = $true }
    } catch {}
    try {
        $j = Invoke-RestMethod -Uri 'https://szmap.ru/assets/api.php?region=ALL' -TimeoutSec 10 -Headers $h
        if ($j.EU) { $res.Szmap = $j.EU; $res.SzmapOk = $true; $res.ServerTime = $j.serverTime; $res.LocalAt = [double][DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() }
    } catch {}
    try {
        $j = Invoke-RestMethod -Uri 'https://lunar-zone.com/web-api/snowstorm/status' -TimeoutSec 10 -Headers $h
        if ($j.regions -and $j.regions.EU) { $res.Storm = $j.regions.EU; $res.StormOk = $true }
    } catch {}
    if ($season) {
        try {
            $j = Invoke-RestMethod -Uri $season -TimeoutSec 10 -Headers @{ 'User-Agent' = 'SZStormNotifier'; 'Accept' = 'application/vnd.github.raw+json' }
            if ($j -is [string]) { $j = $j | ConvertFrom-Json }
            if ($j.storms) { $res.Season = $j.storms }
        } catch {}
    }
    if ($token -and $channel) {
        try {
            $dh = @{ 'Authorization' = "Bot $token"; 'User-Agent' = 'DiscordBot (https://github.com, 3.0) SZStormNotifier' }
            $msgs = Invoke-RestMethod -Uri "https://discord.com/api/v10/channels/$channel/messages?limit=15" -TimeoutSec 10 -Headers $dh
            $res.Discord = @($msgs); $res.DiscordOk = $true
        } catch {
            $code = $null; try { $code = [int]$_.Exception.Response.StatusCode } catch {}
            $res.DiscordErr = switch ($code) {
                401 { 'неверный токен бота' }
                403 { 'бот не видит канал — проверь права' }
                404 { 'канал не найден — проверь ID' }
                default { if ($code) { "ошибка $code" } else { 'нет связи с Discord' } }
            }
        }
    }
    $res
}

$State = @{
    End = (ConvertTo-Ms $Settings.LastEnd); Start = (ConvertTo-Ms $Settings.LastStart)
    Storm = $null; StormAt = $null
    LunarOk = $null; SzmapOk = $null; StormOk = $null; AnyFetch = $false
    DiscordOk = $null; DiscordErr = $null; DiscordInfo = $null; DiscordForecast = $null
    Fetch = $null; FetchHandle = $null; LastFetch = [datetime]::MinValue
    Notified = @{ start = $Settings.LastStart; chance = $null }
    StormWarnAt = 0.0; StormStartAt = 0.0; TrayKey = $null
    SeasonNext = [datetime]::MinValue; SeasonOn = $true
}

function Set-StormAnchor([double]$startMs, [string]$src) {
    $Settings.StormAnchor = $startMs; $Settings.StormAnchorSrc = $src; Save-Settings
}

# ---------- разбор сообщений Discord ----------
$ReStorm = '(?i)snow\s*storm|blizzard|frost|weather|снеж|бур[яиюе]|метел|мороз'
$ReErupt = '(?i)eruption|emission|blowout|выброс'
function Get-TimesFromText([string]$text, [double]$msgMs) {
    $out = @()
    foreach ($m in [regex]::Matches($text, '<t:(\d{9,11})(?::[a-zA-Z])?>')) { $out += [double]$m.Groups[1].Value * 1000 }
    if (-not $out.Count) {
        $m = [regex]::Match($text, '\b(\d{1,2}):(\d{2})(?::(\d{2}))?\b')
        if ($m.Success -and $msgMs) {
            $d = [DateTimeOffset]::FromUnixTimeMilliseconds([int64]$msgMs).LocalDateTime.Date
            $sec = if ($m.Groups[3].Success) { [int]$m.Groups[3].Value } else { 0 }
            $t = $d.AddHours([int]$m.Groups[1].Value).AddMinutes([int]$m.Groups[2].Value).AddSeconds($sec)
            $ms = [double]([DateTimeOffset]$t).ToUnixTimeMilliseconds()
            if ($ms -gt $msgMs + 6 * 3600000) { $ms -= 86400000 }
            $out += $ms
        }
    }
    $out
}
function Read-DiscordMessages($msgs) {
    $now = Get-NowMs
    $info = @{ Count = 0; StormStart = $null; StormEnd = $null; StormForecast = $null; ErStarts = @(); ErEnds = @(); Empty = 0 }
    foreach ($msg in $msgs) {
        $info.Count++
        $msgMs = ConvertTo-Ms $msg.timestamp
        $parts = @("$($msg.content)")
        $fields = @()
        foreach ($e in @($msg.embeds)) {
            if (-not $e) { continue }
            $parts += "$($e.title) $($e.description) $($e.author.name) $($e.footer.text)"
            foreach ($f in @($e.fields)) { if ($f) { $fields += $f; $parts += "$($f.name) $($f.value)" } }
        }
        $all = $parts -join ' '
        if (-not $all.Trim()) { $info.Empty++; continue }
        $isStorm = $all -match $ReStorm
        $isErupt = (-not $isStorm) -and ($all -match $ReErupt)
        if (-not $isStorm -and -not $isErupt) { continue }

        $start = $null; $end = $null; $fc = $null
        foreach ($f in $fields) {
            $t = @(Get-TimesFromText "$($f.value)" $msgMs)
            if (-not $t.Count) { continue }
            $n = "$($f.name)"
            if     ($n -match '(?i)next|expect|forecast|ожида|следующ|прогноз') { $fc = $t[0] }
            elseif ($n -match '(?i)end|over|finish|закончил|оконч|конец')        { $end = $t[0] }
            elseif ($n -match '(?i)start|begin|began|начал|начало')               { $start = $t[0] }
        }
        if (-not $start -and -not $end) {
            # Сообщение без полей времени — смотрим на текст
            if ($all -match '(?i)receding|ended|over|decline|закончил|стихает|отступает') { $end = ConvertTo-Ms (Get-First $msg.edited_timestamp $msg.timestamp) }
            elseif ($all -match '(?i)start|begin|approach|incoming|raging|начал|приближ|бушует') { $start = $msgMs }
        }

        if ($isStorm) {
            if (-not $info.StormStart -and -not $info.StormEnd -and ($start -or $end)) {
                $info.StormStart = $start; $info.StormEnd = $end
                if ($start -and $end -and $end -lt $start) { $info.StormEnd = $null }
            }
            if (-not $info.StormForecast -and $fc -and $fc -gt $now) { $info.StormForecast = $fc }
        } else {
            if ($start) { $info.ErStarts += $start }
            if ($end)   { $info.ErEnds += $end }
        }
    }
    $info
}

function Merge-Result($res) {
    $now = Get-NowMs
    $State.AnyFetch = $true
    $ends = @(); $starts = @()
    if ($res.LunarOk) {
        $State.LunarOk = Get-Date
        $ends += ConvertTo-Ms $res.Lunar.previousEnd
        $starts += ConvertTo-Ms $res.Lunar.currentStart
        $starts += ConvertTo-Ms $res.Lunar.previousStart
    }
    if ($res.SzmapOk -and $res.ServerTime) {
        $st = ConvertTo-Ms $res.ServerTime
        if ($st) { $off = $st - $res.LocalAt; $script:ClockOffset = if ([math]::Abs($off) -gt 30000 -and [math]::Abs($off) -lt 86400000) { $off } else { 0.0 } }
    }
    if ($res.SzmapOk) {
        $State.SzmapOk = Get-Date
        $ends += ConvertTo-Ms $res.Szmap.previousEnd
        $starts += ConvertTo-Ms $res.Szmap.currentStart
    }

    # Discord
    if ($res.DiscordOk) {
        $info = Read-DiscordMessages $res.Discord
        $State.DiscordOk = Get-Date; $State.DiscordErr = $null; $State.DiscordInfo = $info
        if ($info.Count -gt 0 -and $info.Empty -eq $info.Count) { $State.DiscordErr = 'сообщения пустые — включи Message Content Intent' }
        $starts += $info.ErStarts; $ends += $info.ErEnds
        $anchor = ConvertTo-Ms $Settings.StormAnchor
        if ($info.StormStart -and $info.StormStart -le $now + 60000 -and (-not $anchor -or [math]::Abs($info.StormStart - $anchor) -gt 30000)) {
            if (-not $anchor -or $info.StormStart -gt $anchor - 30000) { Set-StormAnchor $info.StormStart 'discord' }
        }
        if ($info.StormEnd -and $info.StormEnd -le $now + 60000) {
            $le = ConvertTo-Ms $Settings.StormLastEnd
            if (-not $le -or $info.StormEnd -gt $le) {
                $Settings.StormLastEnd = $info.StormEnd
                if (-not $info.StormStart) {
                    $a = $info.StormEnd - $StormDur * 1000
                    if (-not $anchor -or $a -gt $anchor) { $Settings.StormAnchor = $a; $Settings.StormAnchorSrc = 'discord' }
                }
                Save-Settings
            }
        }
        $State.DiscordForecast = $info.StormForecast
    } elseif ($res.DiscordErr) { $State.DiscordErr = $res.DiscordErr }

    $ends   = @($ends   | Where-Object { $_ -and $_ -le $now + 60000 })
    $starts = @($starts | Where-Object { $_ -and $_ -le $now + 60000 })
    $changed = $false
    if ($ends.Count)   { $e = ($ends   | Measure-Object -Maximum).Maximum; if (-not $State.End   -or $e -gt $State.End)   { $State.End = $e;   $changed = $true } }
    if ($starts.Count) { $s = ($starts | Measure-Object -Maximum).Maximum; if (-not $State.Start -or $s -gt $State.Start) { $State.Start = $s; $changed = $true } }
    if ($changed) { $Settings.LastEnd = $State.End; $Settings.LastStart = $State.Start; Save-Settings }

    # даты события с GitHub
    if ($res.Season) {
        $f = ConvertTo-Ms $res.Season.from; $u = ConvertTo-Ms $res.Season.until
        if ($f -and $u -and $u -gt $f) {
            $State.SeasonNext = (Get-Date).AddHours(3)
            if ("$f|$u" -ne "$($Settings.StormFrom)|$($Settings.StormUntil)") { $Settings.StormFrom = $f; $Settings.StormUntil = $u; Save-Settings }
        }
    }

    # Lunar (бури)
    if ($res.StormOk) {
        $State.StormOk = Get-Date
        $State.Storm = $res.Storm; $State.StormAt = $now
        $started = ConvertTo-Ms $res.Storm.started_at
        $lastEnd = ConvertTo-Ms $res.Storm.last_ended_at
        $anchor = ConvertTo-Ms $Settings.StormAnchor
        if ($started -and $started -le $now -and (-not $anchor -or $started -gt $anchor + 60000)) { Set-StormAnchor $started 'lunar' }
        if ($lastEnd -and $lastEnd -le $now) {
            $le = ConvertTo-Ms $Settings.StormLastEnd
            if (-not $le -or $lastEnd -gt $le) { $Settings.StormLastEnd = $lastEnd; Save-Settings }
        }
    }
}

function Start-Fetch {
    if ($State.Fetch) { return }
    $ps = [PowerShell]::Create()
    $season = ''; if ((Get-Date) -ge $State.SeasonNext) { $season = $SeasonApi; $State.SeasonNext = (Get-Date).AddMinutes(10) }
    [void]$ps.AddScript($FetchScript).AddArgument('').AddArgument('').AddArgument($season)
    $State.Fetch = $ps; $State.FetchHandle = $ps.BeginInvoke(); $State.LastFetch = Get-Date
}
function Complete-Fetch {
    if (-not $State.Fetch -or -not $State.FetchHandle.IsCompleted) { return $false }
    try { $out = $State.Fetch.EndInvoke($State.FetchHandle); if ($out.Count) { Merge-Result $out[0] } } catch {}
    $State.Fetch.Dispose(); $State.Fetch = $null; $State.FetchHandle = $null
    return $true
}

# ---------- модель: буря ----------
# Kind: live / soon / wait / nodata;  Big — главный текст;  Side — подпись справа;  Progress 0..1
# Идёт ли сейчас зимнее событие с бурями: даты с GitHub (или встроенные) либо живая буря от Lunar
function Test-StormSeason {
    $now = Get-NowMs
    if ($State.Storm -and $State.StormAt -and ($now - $State.StormAt) -lt 120000) {
        $ph = Get-First $State.Storm.timeline.phase $State.Storm.phase
        $fc = ConvertTo-Ms (Get-First $State.Storm.timeline.forecast_at $State.Storm.forecast_at)
        if ($ph -in 'PREPARATION','ACTIVE','ENDING' -or ($fc -and $fc -gt $now)) { return $true }
    }
    $f = ConvertTo-Ms $Settings.StormFrom; $u = ConvertTo-Ms $Settings.StormUntil
    if (-not $f -or -not $u) { $f = $StormEventStart; $u = $StormEventEnd }
    return ($now -ge $f -and $now -lt $u)
}
function Get-StormView {
    $now = Get-NowMs
    $v = @{ Kind = 'nodata'; Big = 'нет данных'; Side = 'жду данных о выбросе'; Progress = 0.0; Next = $null; Live = $false; Approx = $true }
    $lead = [int]$Settings.StormLead * 60

    # 1) Живые данные Lunar (не старше 2 минут)
    $st = $State.Storm
    if ($st -and $State.StormAt -and ($now - $State.StormAt) -lt 120000) {
        $tl = $st.timeline
        $phase   = Get-First $tl.phase $st.phase
        $expEnd  = ConvertTo-Ms (Get-First $tl.expected_end_at $st.expected_end_at)
        $fc      = ConvertTo-Ms (Get-First $tl.forecast_at $st.forecast_at)
        $started = ConvertTo-Ms $st.started_at
        $prob    = Get-First $tl.probability_percent $st.probability_percent
        if ($phase -in 'PREPARATION','ACTIVE','ENDING' -and $expEnd -and $expEnd -gt $now) {
            $v.Kind = 'live'; $v.Live = $true; $v.Approx = $false
            $v.Big = "идёт · ещё $(Format-Short (($expEnd - $now) / 1000))"
            $v.Side = "до $(Format-Local $expEnd)"
            $v.Progress = if ($started) { Clamp01 (($now - $started) / ($expEnd - $started)) } else { 0.5 }
            return $v
        }
        if ($fc -and $fc -gt $now) {
            $left = ($fc - $now) / 1000
            $v.Kind = if ($left -le $lead) { 'soon' } else { 'wait' }
            $v.Approx = $false; $v.Next = $fc
            $v.Big = "через $(Format-Short $left)"
            $v.Side = if ($null -ne $prob) { "в $(Format-Local $fc) · $prob%" } else { "в $(Format-Local $fc)" }
            $v.Progress = Clamp01 (1 - $left / $StormGap)
            return $v
        }
    }

    # Зимнее событие закончилось — бурь больше нет (если только Lunar не покажет живую бурю выше)
    if (-not (Test-StormSeason)) {
        $v.Kind = 'maint'; $v.Big = 'бурь нет'; $v.Side = 'зимнее событие закончилось'
        return $v
    }

    # 2) Последняя известная буря (Discord / Lunar / вручную) или авто: первая буря через ~5 мин после выброса
    $A  = ConvertTo-Ms $Settings.StormAnchor
    $LE = ConvertTo-Ms $Settings.StormLastEnd
    $exact = ($Settings.StormAnchorSrc -in 'discord','lunar')
    $durMs = $StormDur * 1000; $P = ($StormDur + $StormGap) * 1000

    $erEnd = $null
    if ($State.Start -and ($now - $State.Start) -lt $EmissionDuration * 1000) { $erEnd = $State.Start + $EmissionDuration * 1000 }
    elseif ($State.End) { $erEnd = $State.End; if ($State.Start -and $State.Start + $EmissionDuration * 1000 -gt $erEnd) { $erEnd = $State.Start + $EmissionDuration * 1000 } }
    if ($erEnd) {
        $autoA = $erEnd + $StormAfterEr * 1000
        # выброс сбрасывает расписание бурь: если он был позже известной бури — считаем от него
        if (-not $A -or $autoA -gt $A + 60000) { $A = $autoA; $exact = $false; if ($LE -and $LE -lt $A) { $LE = $null } }
    }
    if (-not $A -and -not $LE) { return $v }

    # Первая буря после выброса ещё впереди
    if ($A -and $now -lt $A -and (-not $LE -or $LE -lt $A)) {
        $left = ($A - $now) / 1000
        $v.Kind = if ($left -le $lead) { 'soon' } else { 'wait' }
        $v.Next = $A; $v.Approx = $true
        $v.Big = "через ~$(Format-Short $left)"
        $v.Side = "≈ $(Format-Local $A) · после выброса"
        $v.Progress = Clamp01 (1 - $left / $StormGap)
        return $v
    }

    # Буря идёт: начало известно, конца ещё нет
    if ($A -and $now -ge $A -and (-not $LE -or $LE -lt $A) -and $now -lt $A + $durMs + 120000) {
        $endAt = $A + $durMs
        $v.Kind = 'live'; $v.Live = $true; $v.Approx = -not $exact
        $tilde = if ($exact) { '' } else { '~' }
        $v.Big = if ($now -lt $endAt) { "идёт · ещё $tilde$(Format-Short (($endAt - $now) / 1000))" } else { 'идёт · вот-вот стихнет' }
        $v.Side = "$(if (-not $exact) { '≈ ' })$(Format-Local $A)–$(Format-Local $endAt)"
        $v.Progress = Clamp01 (($now - $A) / $durMs)
        return $v
    }

    # Конец последней бури (известный или расчётный)
    $base = if ($LE -and (-not $A -or $LE -ge $A)) { $LE } else { $A + $durMs }
    if ($now - $base -gt $StormMaxAge * 1000) { $v.Side = 'жду данных о выбросе'; return $v }

    if ($State.DiscordForecast -and $State.DiscordForecast -gt $now) {
        $next = $State.DiscordForecast; $v.Approx = $false
    } else {
        $next = $base + $StormGap * 1000
        $k = 0
        while ($next + $durMs -le $now -and $k -lt 20) { $next += $P; $k++ }
        $v.Approx = $true
        # Между выбросами только две бури: после второй — тишина до следующего выброса
        if ($erEnd -and $next -gt $erEnd + $StormAfterEr * 1000 + $P + 900000) {
            $v.Kind = 'maint'; $v.Approx = $true; $v.Next = $null
            $v.Big = 'после выброса'
            $v.Side = 'обе бури прошли · следующая ~5 мин после выброса'
            $v.Progress = 0.0
            return $v
        }
        if ($now -ge $next) {
            # по прогнозу буря должна идти, а подтверждения нет
            $endAt = $next + $durMs
            $v.Kind = 'live'; $v.Live = $true
            $v.Big = "идёт · ещё ~$(Format-Short (($endAt - $now) / 1000))"
            $v.Side = "≈ $(Format-Local $next)–$(Format-Local $endAt)"
            $v.Progress = Clamp01 (($now - $next) / $durMs)
            return $v
        }
    }
    $left = ($next - $now) / 1000
    $v.Kind = if ($left -le $lead) { 'soon' } else { 'wait' }
    $v.Next = $next
    $pre = if ($v.Approx) { '~' } else { '' }
    $v.Big = "через $pre$(Format-Short $left)"
    $v.Side = if ($v.Approx) { "≈ $(Format-Local $next)" } else { "в $(Format-Local $next)" }
    $v.Progress = Clamp01 (1 - $left / $StormGap)
    return $v
}

# ---------- модель: выброс ----------
function Get-EmissionView {
    $v = @{ Kind = 'nodata'; Big = 'нет данных'; Side = ''; Progress = 0.0; Pct = 0; Key = $null; Live = $false }
    $now = Get-NowMs
    if ($State.Start) {
        $left = $EmissionDuration - ($now - $State.Start) / 1000
        if ($left -gt 0) {
            $v.Kind = 'live'; $v.Live = $true; $v.Pct = 100
            $v.Big = "идёт · ещё $(Format-Short $left)"
            $v.Side = 'в укрытие!'
            $v.Progress = Clamp01 (1 - $left / $EmissionDuration)
            $v.Key = "start|$($State.Start)"
            return $v
        }
    }
    $end = $State.End
    if ($State.Start -and ($State.Start + $EmissionDuration * 1000) -gt $end) { $end = $State.Start + $EmissionDuration * 1000 }
    if (-not $end) { return $v }
    $c = ($now - $end) / 1000
    $v.Key = "chance|$end"
    if ($c -gt $MaintThreshold) {
        $fresh = ($State.LunarOk -and ((Get-Date) - $State.LunarOk).TotalMinutes -lt 10) -or ($State.SzmapOk -and ((Get-Date) - $State.SzmapOk).TotalMinutes -lt 10)
        $v.Kind = if ($fresh) { 'maint' } else { 'nodata' }
        $v.Big = if ($fresh) { 'техработы?' } else { 'нет свежих данных' }
        $v.Side = "последний был в $(Format-Local $end)"; return $v
    }
    $p = Get-Chance $c
    $v.Pct = $p
    $w0 = $SafeThreshold - 600
    if ($c -lt $w0) {
        $v.Kind = 'wait'
        $v.Progress = Clamp01 ($c / $w0)
        $v.Big = "окно через $(Format-Short ($w0 - $c))"
        $v.Side = "$(Format-Local ($end + $w0 * 1000))–$(Format-Local ($end + $CycleLength * 1000))"
    } else {
        $v.Kind = if ($p -ge 50) { 'soon' } else { 'warm' }
        $v.Progress = Clamp01 (($c - $w0) / ($CycleLength - $w0))
        $v.Big = "шанс $p%"
        $v.Side = "окно до $(Format-Local ($end + $CycleLength * 1000))"
    }
    return $v
}

$ParseIdx = [array]::IndexOf($args, '-parse')
if ($ParseIdx -ge 0) {
    # Отладка: разобрать сообщения Discord из JSON-файла
    $msgs = Get-Content $args[$ParseIdx + 1] -Raw -Encoding UTF8 | ConvertFrom-Json
    $i = Read-DiscordMessages @($msgs)
    "storm start: $(if ($i.StormStart) { Format-Local $i.StormStart }) end: $(if ($i.StormEnd) { Format-Local $i.StormEnd }) forecast: $(if ($i.StormForecast) { Format-Local $i.StormForecast })"
    "eruption starts: $(($i.ErStarts | % { Format-Local $_ }) -join ',') ends: $(($i.ErEnds | % { Format-Local $_ }) -join ',')"
    return
}

if ($OnceMode) {
    Merge-Result (& $FetchScript '' '' $SeasonApi)
    $s = Get-StormView; $e = Get-EmissionView
    "БУРЯ    {0} | {1} | {2:N2}" -f $s.Big, $s.Side, $s.Progress
    "ВЫБРОС  {0} | {1} | {2:N2}" -f $e.Big, $e.Side, $e.Progress
    "Lunar выбросы: $([bool]$State.LunarOk) · szmap: $([bool]$State.SzmapOk) · Lunar бури: $([bool]$State.StormOk) · часы: $([math]::Round(($script:ClockOffset)/1000)) с"
    # Проверка: прогон по времени вперёд (-sweep <мин> [-fakeer <через сколько мин выброс>])
    $sw = [array]::IndexOf($args, '-sweep')
    if ($sw -ge 0) {
        $span = [int]$args[$sw + 1]; $fe = [array]::IndexOf($args, '-fakeer'); $erAt = if ($fe -ge 0) { [int]$args[$fe + 1] } else { -1 }
        $base = $script:DebugShift; $prevS = ''; $prevE = ''
        for ($m = 0; $m -le $span; $m += 1) {
            $script:DebugShift = $base + $m * 60000
            if ($erAt -ge 0 -and $m -eq $erAt) { $State.Start = Get-NowMs; $State.End = $null }
            if ($erAt -ge 0 -and $m -eq $erAt + 4) { $State.End = Get-NowMs }
            $s = Get-StormView; $e = Get-EmissionView
            $ks = "$($s.Kind)|$($s.Big -replace '\d+','#')"; $ke = "$($e.Kind)|$($e.Big -replace '\d+','#')"
            if ($ks -ne $prevS -or $ke -ne $prevE -or $m % 30 -eq 0) {
                "{0} | БУРЯ {1,-6} {2,-26} {3,-30} | ВЫБРОС {4,-5} {5,-22} {6}" -f (Format-Local (Get-NowMs)), $s.Kind, $s.Big, $s.Side, $e.Kind, $e.Big, $e.Side
                $prevS = $ks; $prevE = $ke
            }
        }
    }
    return
}

# ---------- оформление ----------
function C([string]$hex) { [System.Drawing.ColorTranslator]::FromHtml($hex) }
function A([int]$a, [string]$hex) { [System.Drawing.Color]::FromArgb($a, (C $hex)) }
$Col = @{
    Text = C '#eef4fb'; Muted = C '#9fb0c8'; Dim = C '#6f819c'
    Card = A 90 '#081120'; CardEdge = A 70 '#bfe3ff'; Track = A 120 '#c8dcf0'
    Input = C '#0f1a2b'; InputEdge = C '#2a3a55'
    wait = C '#34d399'; warm = C '#facc15'; soon = C '#fb923c'; live = C '#f87171'; maint = C '#94a3b8'; nodata = C '#7b8aa3'
}
$Fonts = @{
    Title = New-Object System.Drawing.Font 'Segoe UI Semibold', 12.5
    Label = New-Object System.Drawing.Font 'Segoe UI Semibold', 9
    Big   = New-Object System.Drawing.Font 'Segoe UI Semibold', 19
    Side  = New-Object System.Drawing.Font 'Segoe UI', 9.5
    Small = New-Object System.Drawing.Font 'Segoe UI', 8.5
    Ui    = New-Object System.Drawing.Font 'Segoe UI', 9.5
}
# Шрифты для ручной отрисовки (в пикселях 96 dpi; масштаб даёт ScaleTransform)
$PxU = [System.Drawing.GraphicsUnit]::Pixel; $Reg = [System.Drawing.FontStyle]::Regular
$PF = @{
    Label = New-Object System.Drawing.Font 'Segoe UI Semibold', 12, $Reg, $PxU
    Big   = New-Object System.Drawing.Font 'Segoe UI Semibold', 25.5, $Reg, $PxU
    Side  = New-Object System.Drawing.Font 'Segoe UI', 12.5, $Reg, $PxU
}
function New-RoundPath([System.Drawing.RectangleF]$r, [float]$rad) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $rad * 2
    $p.AddArc($r.X, $r.Y, $d, $d, 180, 90)
    $p.AddArc($r.Right - $d, $r.Y, $d, $d, 270, 90)
    $p.AddArc($r.Right - $d, $r.Bottom - $d, $d, $d, 0, 90)
    $p.AddArc($r.X, $r.Bottom - $d, $d, $d, 90, 90)
    $p.CloseFigure(); $p
}
# ---------- значок ----------
if (-not ('SZIcon' -as [type])) {
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.IO; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging; using System.Drawing.Text;
// Значок приложения: плитка с градиентом + снежинка / знак радиации / минуты. Рисуется отдельно под каждый размер.
public static class SZIcon {
    static GraphicsPath Tile(float s) {
        float d = s * 0.54f, m = s < 24 ? 0f : s * 0.02f, w = s - 2 * m; GraphicsPath p = new GraphicsPath();
        p.AddArc(m, m, d, d, 180, 90); p.AddArc(m + w - d, m, d, d, 270, 90); p.AddArc(m + w - d, m + w - d, d, d, 0, 90); p.AddArc(m, m + w - d, d, d, 90, 90);
        p.CloseFigure(); return p;
    }
    public static Bitmap Draw(int size, string sign, Color top, Color bottom) {
        Bitmap bmp = new Bitmap(size, size, PixelFormat.Format32bppArgb); float s = size, c = s / 2f;
        using (Graphics g = Graphics.FromImage(bmp)) {
            g.SmoothingMode = SmoothingMode.AntiAlias; g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            using (GraphicsPath t = Tile(s)) {
                using (LinearGradientBrush b = new LinearGradientBrush(new RectangleF(0, -1, s, s + 2), top, bottom, 60f)) g.FillPath(b, t);
                if (size >= 32) {
                    g.SetClip(t);
                    using (GraphicsPath gl = new GraphicsPath()) { gl.AddEllipse(-s * 0.3f, -s * 0.75f, s * 1.6f, s * 1.15f);
                        using (LinearGradientBrush hb = new LinearGradientBrush(new RectangleF(0, -1, s, s * 0.45f), Color.FromArgb(75, 255, 255, 255), Color.FromArgb(8, 255, 255, 255), 90f)) g.FillPath(hb, gl); }
                    g.ResetClip();
                }
            }
            if (sign == "snow") Snow(g, s, c); else if (sign == "rad") Rad(g, s, c, Color.White); else if (sign == "radsun") Rad(g, s, c, Color.FromArgb(255, 190, 77)); else Num(g, s, sign);
        }
        return bmp;
    }
    static void Snow(Graphics g, float s, float c) {
        float R = s * 0.36f, w = s < 20 ? 1.5f : Math.Max(s * 0.074f, 1.9f);
        using (Pen p = new Pen(Color.White, w)) {
            p.StartCap = LineCap.Round; p.EndCap = LineCap.Round; p.LineJoin = LineJoin.Round;
            for (int i = 0; i < 6; i++) {
                double a = Math.PI / 3 * i - Math.PI / 2; float dx = (float)Math.Cos(a), dy = (float)Math.Sin(a);
                g.DrawLine(p, c, c, c + dx * R, c + dy * R);
                if (s < 20) continue;                                   // на 16 px веточки слились бы в кашу
                float k = R * 0.58f, l = R * 0.36f;
                foreach (double q in new double[] { 0.85, -0.85 })
                    g.DrawLine(p, c + dx * k, c + dy * k, c + dx * k + (float)Math.Cos(a + q) * l, c + dy * k + (float)Math.Sin(a + q) * l);
            }
        }
    }
    static void Rad(Graphics g, float s, float c, Color col) {
        float R = s * 0.37f, r0 = s * 0.135f, dot = s * 0.085f;
        using (SolidBrush br = new SolidBrush(col)) using (GraphicsPath p = new GraphicsPath()) {
            for (int i = 0; i < 3; i++) { float st = -120 + 120 * i; p.StartFigure(); p.AddArc(c - R, c - R, 2 * R, 2 * R, st, 60); p.AddArc(c - r0, c - r0, 2 * r0, 2 * r0, st + 60, -60); p.CloseFigure(); }
            g.FillPath(br, p); g.FillEllipse(br, c - dot, c - dot, dot * 2, dot * 2);
        }
    }
    static void Num(Graphics g, float s, string t) {
        using (GraphicsPath p = new GraphicsPath()) using (FontFamily f = new FontFamily("Segoe UI")) {
            p.AddString(t, f, (int)FontStyle.Bold, 100, PointF.Empty, StringFormat.GenericTypographic);
            RectangleF b = p.GetBounds(); float k = Math.Min(s * 0.62f / b.Height, s * 0.76f / b.Width);
            using (Matrix m = new Matrix()) { m.Translate(s / 2f, s / 2f); m.Scale(k, k); m.Translate(-(b.X + b.Width / 2), -(b.Y + b.Height / 2)); p.Transform(m); }
            g.FillPath(Brushes.White, p);
        }
    }
    // .ico в памяти со всеми размерами: чётко при любом масштабе экрана
    public static byte[] Ico(string sign, Color top, Color bottom) {
        int[] sz = { 16, 20, 24, 28, 32, 40, 48, 64 }; byte[][] d = new byte[sz.Length][];
        for (int i = 0; i < sz.Length; i++) using (Bitmap b = Draw(sz[i], sign, top, bottom)) d[i] = Dib(b);
        MemoryStream ms = new MemoryStream(); BinaryWriter w = new BinaryWriter(ms);
        w.Write((short)0); w.Write((short)1); w.Write((short)sz.Length); int off = 6 + 16 * sz.Length;
        for (int i = 0; i < sz.Length; i++) { w.Write((byte)sz[i]); w.Write((byte)sz[i]); w.Write((short)0); w.Write((short)1); w.Write((short)32); w.Write(d[i].Length); w.Write(off); off += d[i].Length; }
        foreach (byte[] x in d) w.Write(x); w.Flush(); return ms.ToArray();
    }
    static byte[] Dib(Bitmap b) {
        int n = b.Width, mask = ((n + 31) / 32) * 4; MemoryStream ms = new MemoryStream(); BinaryWriter w = new BinaryWriter(ms);
        w.Write(40); w.Write(n); w.Write(n * 2); w.Write((short)1); w.Write((short)32); w.Write(0); w.Write(n * n * 4 + mask * n); w.Write(0); w.Write(0); w.Write(0); w.Write(0);
        for (int y = n - 1; y >= 0; y--) for (int x = 0; x < n; x++) w.Write(b.GetPixel(x, y).ToArgb());
        w.Write(new byte[mask * n]); w.Flush(); return ms.ToArray();
    }
}
"@
}
$IconLooks = @{
    calm  = 'snow', '#4cc9ff', '#2459e6';  soon = '',    '#ffb545', '#f0641e';  storm  = 'snow', '#ff7a85', '#c81e4a'
    calmrad = 'radsun', '#74401f', '#2b170f';  nodatarad = 'rad', '#a39a92', '#5a524c'
    risk  = 'rad',  '#ffc23d', '#e07a0c';  emis = 'rad', '#ff6b5e', '#c4162a';  nodata = 'snow', '#8b9bb4', '#4b5a73'
}
function Set-AppIcon([string]$look, [string]$num) {
    $d = $IconLooks[$look]; $sign = if ($look -eq 'soon') { $num } else { $d[0] }
    $bytes = [SZIcon]::Ico($sign, (C $d[1]), (C $d[2]))
    $old = $State.Icons      # только свои: $form.Icon вначале — общая иконка Windows, её освобождать нельзя
    $tray.Icon = New-Object System.Drawing.Icon (New-Object System.IO.MemoryStream (,$bytes)), ([System.Windows.Forms.SystemInformation]::SmallIconSize)
    $form.Icon = New-Object System.Drawing.Icon (New-Object System.IO.MemoryStream (,$bytes))
    $State.Icons = @($tray.Icon, $form.Icon)
    foreach ($i in $old) { if ($i) { $i.Dispose() } }
}
# Общие кисти фонов: рисуют в $g вызывающей функции
function Add-Glow($cx, $cy, $rx, $ry, [System.Drawing.Color]$c) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $p.AddEllipse([float]($cx - $rx), [float]($cy - $ry), [float]($rx * 2), [float]($ry * 2))
    $b = New-Object System.Drawing.Drawing2D.PathGradientBrush $p
    $b.CenterColor = $c; $b.SurroundColors = @([System.Drawing.Color]::FromArgb(0, $c))
    $g.FillPath($b, $p); $b.Dispose(); $p.Dispose()
}
function Add-Ridge([double]$baseY, [double]$amp, [System.Drawing.Color]$c, [int]$seed) {
    $r = New-Object System.Random $seed
    $pts = New-Object System.Collections.Generic.List[System.Drawing.PointF]
    $pts.Add((New-Object System.Drawing.PointF 0, $H))
    $y = $baseY
    for ($x = 0; $x -le $W; $x += 6) {
        $y += ($r.NextDouble() - 0.5) * $amp
        $y = [math]::Min($baseY + $amp * 2, [math]::Max($baseY - $amp * 2, $y))
        $pts.Add((New-Object System.Drawing.PointF $x, $y))
    }
    $pts.Add((New-Object System.Drawing.PointF $W, $H))
    $g.FillPolygon((New-Object System.Drawing.SolidBrush $c), $pts.ToArray())
}
function Add-Tree([double]$x, [double]$base, [double]$th, [System.Drawing.Color]$c) {
    $b = New-Object System.Drawing.SolidBrush $c
    for ($k = 0; $k -lt 4; $k++) {
        $ty = $base - $th + $k * $th * 0.22; $tw = $th * (0.16 + $k * 0.09)
        $g.FillPolygon($b, @((New-Object System.Drawing.PointF $x, $ty), (New-Object System.Drawing.PointF ($x - $tw), ($ty + $th * 0.34)), (New-Object System.Drawing.PointF ($x + $tw), ($ty + $th * 0.34))))
    }
    $g.FillRectangle($b, [float]($x - 1.5), [float]($base - $th * 0.12), 3, [float]($th * 0.14))
}

# Фон без зимнего события: тёплый закат над Зоной — станция с градирнями, туман, трава, искры
function New-BackgroundZone([int]$W, [int]$H, [int]$S) {
    $bmp = New-Object System.Drawing.Bitmap ([int][math]::Ceiling($W * $Sc)), ([int][math]::Ceiling($H * $Sc))
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.ScaleTransform([float]$Sc, [float]$Sc)
    $g.SmoothingMode = 'AntiAlias'
    $rnd = New-Object System.Random 1986
    $gy = $S * 0.80      # линия земли

    # небо
    $sky = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.Rectangle 0, 0, $W, ([int]$gy + 2)), (C '#1a1426'), (C '#b4531c'), 90
    $blend = New-Object System.Drawing.Drawing2D.ColorBlend 4
    $blend.Colors = @((C '#17131f'), (C '#3a2026'), (C '#7a3a1e'), (C '#b8651f'))
    $blend.Positions = @(0.0, 0.40, 0.76, 1.0)
    $sky.InterpolationColors = $blend
    $g.FillRectangle((New-Object System.Drawing.SolidBrush (C '#0b0a08')), 0, 0, $W, $H)
    $g.FillRectangle($sky, 0, 0, $W, [int]$gy + 1)
    # облака и солнце у горизонта
    Add-Glow ($W * 0.20) ($S * 0.10) ($W * 0.55) ($S * 0.10) (A 110 '#7c2d3a')
    Add-Glow ($W * 0.80) ($S * 0.20) ($W * 0.50) ($S * 0.08) (A 120 '#c2571f')
    Add-Glow ($W * 0.42) ($S * 0.74) ($W * 0.45) ($S * 0.34) (A 170 '#ffb545')
    $g.FillEllipse((New-Object System.Drawing.SolidBrush (A 225 '#ffd48a')), [float]($W * 0.42 - 12), [float]($S * 0.775 - 12), 24, 24)

    # станция: градирни с паром и труба с красным огнём
    $st = New-Object System.Drawing.SolidBrush (C '#24150f'); $k = $S / 290.0
    foreach ($q in @(@(0.70, 1.0), @(0.86, 0.82))) {
        $cx = $W * $q[0]; $hh = 92 * $k * $q[1]; $bw = 34 * $q[1]; $tw = 20 * $q[1]; $mw = 16 * $q[1]; $top = $gy - $hh
        Add-Glow ($cx + 10) ($top - 12 * $k) ($tw * 2.0) (20 * $k) (A 95 '#e9c39a')
        Add-Glow ($cx + 34) ($top - 24 * $k) ($tw * 2.6) (20 * $k) (A 60 '#e9c39a')
        $tp = New-Object System.Drawing.Drawing2D.GraphicsPath
        $tp.AddBezier([float]($cx - $bw), [float]($gy + 2), [float]($cx - $mw), [float]($gy - $hh * 0.5), [float]($cx - $mw), [float]($gy - $hh * 0.7), [float]($cx - $tw), [float]$top)
        $tp.AddLine([float]($cx - $tw), [float]$top, [float]($cx + $tw), [float]$top)
        $tp.AddBezier([float]($cx + $tw), [float]$top, [float]($cx + $mw), [float]($gy - $hh * 0.7), [float]($cx + $mw), [float]($gy - $hh * 0.5), [float]($cx + $bw), [float]($gy + 2))
        $tp.CloseFigure(); $g.FillPath($st, $tp); $tp.Dispose()
    }
    $g.FillRectangle($st, [float]($W * 0.50), [float]($gy - 30 * $k), [float]($W * 0.13), [float](32 * $k))
    $g.FillRectangle($st, [float]($W * 0.555), [float]($gy - 112 * $k), 6, [float](114 * $k))
    Add-Glow ($W * 0.555 + 3) ($gy - 112 * $k) 9 9 (A 220 '#ff4d3d')

    Add-Ridge ($S * 0.76) 4 (C '#1c120d') 7
    # туман
    Add-Glow ($W * 0.25) ($S * 0.79) ($W * 0.55) ($S * 0.07) (A 70 '#f0a860')
    Add-Glow ($W * 0.85) ($S * 0.80) ($W * 0.45) ($S * 0.06) (A 55 '#f0a860')
    # лес по краям, середина открыта
    for ($i = 0; $i -lt 16; $i++) {
        $u = $rnd.NextDouble() * 0.20; $x = if ($i % 2) { $W * $u } else { $W * (1 - $u * 0.6) }
        Add-Tree $x ($S * 0.87 + $rnd.NextDouble() * 8) ((30 + $rnd.NextDouble() * 44) * $k) (C '#0c0806')
    }
    Add-Ridge ($S * 0.86) 2 (C '#0d0a07') 23
    # сухая трава
    $gp = New-Object System.Drawing.Pen (C '#0d0a07'), 1.1
    for ($i = 0; $i -lt 150; $i++) {
        $x = $rnd.NextDouble() * $W; $l = 4 + $rnd.NextDouble() * 11
        $g.DrawLine($gp, [float]$x, [float]($S * 0.875), [float]($x + ($rnd.NextDouble() - 0.5) * 6), [float]($S * 0.86 - $l))
    }
    # искры
    for ($i = 0; $i -lt 60; $i++) {
        $x = $rnd.NextDouble() * $W; $y = $rnd.NextDouble() * $H; $sz = 0.8 + $rnd.NextDouble() * 1.6
        $g.FillEllipse((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(50 + $rnd.Next(130), 255, 170, 80))), [float]$x, [float]$y, [float]$sz, [float]$sz)
    }
    $g.Dispose()
    $bmp
}

# Фон: ночная заснеженная Зона — сияние, луна, хребты, ели, ЛЭП, снег
function New-Background([int]$W, [int]$H, [int]$S) {
    $bmp = New-Object System.Drawing.Bitmap ([int][math]::Ceiling($W * $Sc)), ([int][math]::Ceiling($H * $Sc))
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.ScaleTransform([float]$Sc, [float]$Sc)
    $g.SmoothingMode = 'AntiAlias'
    $rnd = New-Object System.Random 1986

    # небо
    $sky = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.Rectangle 0, 0, $W, $H), (C '#0b1a33'), (C '#04070f'), 90
    $blend = New-Object System.Drawing.Drawing2D.ColorBlend 4
    $blend.Colors = @((C '#0d2142'), (C '#12304a'), (C '#0a1626'), (C '#05080f'))
    $blend.Positions = @(0.0, 0.32, 0.62, 1.0)
    $sky.InterpolationColors = $blend
    $g.FillRectangle($sky, 0, 0, $W, $H)

    # северное сияние — мягкие пятна
    Add-Glow ($W * 0.15) ($S * 0.05) ($W * 0.60) ($S * 0.14) (A 190 '#2dd4bf')
    Add-Glow ($W * 0.55) ($S * 0.02) ($W * 0.60) ($S * 0.12) (A 170 '#22d3ee')
    Add-Glow ($W * 0.95) ($S * 0.08) ($W * 0.50) ($S * 0.16) (A 180 '#a78bfa')
    Add-Glow ($W * 0.35) ($S * 0.30) ($W * 0.55) ($S * 0.12) (A 120 '#34d399')

    # звёзды
    for ($i = 0; $i -lt 70; $i++) {
        $x = $rnd.NextDouble() * $W; $y = $rnd.NextDouble() * $S * 0.55; $sz = 0.6 + $rnd.NextDouble() * 1.2
        $g.FillEllipse((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(40 + $rnd.Next(120), 255, 255, 255))), [float]$x, [float]$y, [float]$sz, [float]$sz)
    }
    # луна
    Add-Glow ($W * 0.47) ($S * 0.045) 34 34 (A 60 '#dbeafe')
    $g.FillEllipse((New-Object System.Drawing.SolidBrush (A 235 '#e8f1ff')), [float]($W * 0.47 - 9), [float]($S * 0.045 - 9), 18, 18)
    $g.FillEllipse((New-Object System.Drawing.SolidBrush (A 60 '#9fb4d6')), [float]($W * 0.47 - 3), [float]($S * 0.045 - 5), 5, 4)

    # хребет с горизонтальной линией
    Add-Ridge ($S * 0.52) 6 (C '#0d1b2e') 7
    Add-Ridge ($S * 0.64) 7 (C '#0a1524') 11

    # ЛЭП вдалеке
    $pen = New-Object System.Drawing.Pen (A 235 '#02050a'), 1.7
    foreach ($tx in @(($W * 0.22), ($W * 0.62))) {
        $ty = $S * 0.48; $pyH = 46
        $g.DrawLine($pen, [float]($tx - 9), [float]($ty + $pyH), [float]$tx, [float]$ty)
        $g.DrawLine($pen, [float]($tx + 9), [float]($ty + $pyH), [float]$tx, [float]$ty)
        $g.DrawLine($pen, [float]($tx - 12), [float]($ty + 10), [float]($tx + 12), [float]($ty + 10))
        $g.DrawLine($pen, [float]($tx - 8), [float]($ty + 20), [float]($tx + 8), [float]($ty + 20))
        $g.DrawLine($pen, [float]($tx - 6), [float]($ty + 32), [float]($tx + 6), [float]($ty + 20))
        $g.DrawLine($pen, [float]($tx + 6), [float]($ty + 32), [float]($tx - 6), [float]($ty + 20))
    }
    $wire = New-Object System.Drawing.Pen (A 170 '#02050a'), 0.9
    $g.DrawBezier($wire, [float]0, [float]($S * 0.53), [float]($W * 0.1), [float]($S * 0.56), [float]($W * 0.16), [float]($S * 0.53), [float]($W * 0.22 - 12), [float]($S * 0.50 + 10))
    $g.DrawBezier($wire, [float]($W * 0.22 + 12), [float]($S * 0.50 + 10), [float]($W * 0.38), [float]($S * 0.57), [float]($W * 0.48), [float]($S * 0.57), [float]($W * 0.62 - 12), [float]($S * 0.50 + 10))
    $g.DrawBezier($wire, [float]($W * 0.62 + 12), [float]($S * 0.50 + 10), [float]($W * 0.78), [float]($S * 0.57), [float]($W * 0.9), [float]($S * 0.56), [float]$W, [float]($S * 0.54))

    # ели на переднем плане
    $fy = $S * 0.84
    for ($i = 0; $i -lt 26; $i++) {
        $x = $rnd.NextDouble() * $W; $treeH = 30 + $rnd.NextDouble() * 50
        Add-Tree $x ($fy + $rnd.NextDouble() * 18) $treeH (C '#02060c')
    }
    Add-Ridge ($S * 0.88) 3 (C '#03070d') 23
    # снег на земле — лёгкий светлый край
    $snow = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.Rectangle 0, ([int]($S * 0.88)), $W, ($H - [int]($S * 0.88) + 1)), (A 45 '#bcd7f5'), (A 0 '#bcd7f5'), 90
    $g.FillRectangle($snow, 0, [int]($S * 0.88), $W, $H - [int]($S * 0.88) + 1)

    # падающий снег
    for ($i = 0; $i -lt 220; $i++) {
        $x = $rnd.NextDouble() * $W; $y = $rnd.NextDouble() * $H; $sz = 0.8 + $rnd.NextDouble() * 2.4
        $g.FillEllipse((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(50 + $rnd.Next(150), 235, 244, 255))), [float]$x, [float]$y, [float]$sz, [float]$sz)
    }
    # виньетка
    $vp = New-Object System.Drawing.Drawing2D.GraphicsPath
    $vp.AddEllipse([float](-$W * 0.25), [float](-$H * 0.2), [float]($W * 1.5), [float]($H * 1.4))
    $vb = New-Object System.Drawing.Drawing2D.PathGradientBrush $vp
    $vb.CenterColor = [System.Drawing.Color]::FromArgb(0, 0, 0, 0); $vb.SurroundColors = @([System.Drawing.Color]::FromArgb(110, 0, 0, 0))
    $g.FillRectangle($vb, 0, 0, $W, $H)
    $g.Dispose()
    $bmp
}

# ---------- окно ----------
$FormW = 420; $BaseH = 290; $SettingsH = 200
$form = New-Object System.Windows.Forms.Form
$form.Text = 'SZ Storm · EU'
$form.ForeColor = $Col.Text; $form.Font = $Fonts.Ui; $form.BackColor = C '#060b14'
$form.FormBorderStyle = 'FixedSingle'; $form.MaximizeBox = $false; $form.StartPosition = 'CenterScreen'
$form.AutoScaleMode = 'None'
$form.ClientSize = New-Object System.Drawing.Size $FormW, $BaseH
$form.BackgroundImage = New-Background $FormW ($BaseH + $SettingsH) $BaseH
$form.BackgroundImageLayout = 'None'
$setDb = [System.Windows.Forms.Control].GetProperty('DoubleBuffered', [System.Reflection.BindingFlags]'NonPublic,Instance')
$setDb.SetValue($form, $true, $null)
try {
    Add-Type -Namespace SZ -Name Dwm -MemberDefinition '[DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr h, int a, ref int v, int s);'
    $form.Add_HandleCreated({ $one = 1; [void][SZ.Dwm]::DwmSetWindowAttribute($form.Handle, 20, [ref]$one, 4) })
} catch {}

function New-Lbl([string]$text, [int]$x, [int]$y, $font = $Fonts.Ui, $color = $Col.Muted) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $text; $l.ForeColor = $color; $l.Font = $font; $l.AutoSize = $true; $l.BackColor = [System.Drawing.Color]::Transparent
    $l.Location = New-Object System.Drawing.Point $x, $y
    $form.Controls.Add($l); $l
}
[void](New-Lbl 'SZ STORM · EU' 16 12 $Fonts.Title $Col.Text)
$conn = New-Object System.Windows.Forms.Label
$conn.Font = $Fonts.Small; $conn.ForeColor = $Col.Muted; $conn.TextAlign = 'MiddleRight'; $conn.BackColor = [System.Drawing.Color]::Transparent
$conn.Size = New-Object System.Drawing.Size 230, 20; $conn.Location = New-Object System.Drawing.Point 174, 15
$conn.Text = '● загрузка'
$form.Controls.Add($conn)

function New-Row([string]$label, [int]$y) {
    $p = New-Object System.Windows.Forms.Panel
    $p.Size = New-Object System.Drawing.Size 388, 88
    $p.Location = New-Object System.Drawing.Point 16, $y
    $p.BackColor = [System.Drawing.Color]::Transparent; $p.Tag = $label
    $setDb.SetValue($p, $true, $null)
    $p.Add_Paint({
        param($sender, $e)
        $g = $e.Graphics
        $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAliasGridFit'
        $v = if ($sender.Tag -eq 'БУРЯ') { Get-StormView } else { Get-EmissionView }
        $kc = $Col[$v.Kind]
        $g.ScaleTransform([float]$Sc, [float]$Sc)
        $W = $sender.Width / $Sc; $Hh = $sender.Height / $Sc
        $rect = New-Object System.Drawing.RectangleF 0.5, 0.5, ($W - 1.5), ($Hh - 1.5)
        $path = New-RoundPath $rect 14
        $g.FillPath((New-Object System.Drawing.SolidBrush $Col.Card), $path)
        if ($v.Live) { $g.DrawPath((New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(220, $kc)), 1.6), $path) }
        else { $g.DrawPath((New-Object System.Drawing.Pen $Col.CardEdge, 1), $path) }

        $g.FillEllipse((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(70, $kc))), 13, 12, 14, 14)
        $g.FillEllipse((New-Object System.Drawing.SolidBrush $kc), 16, 15, 8, 8)
        $g.DrawString([string]$sender.Tag, $PF.Label, (New-Object System.Drawing.SolidBrush $Col.Muted), 30, 10)
        $sf = New-Object System.Drawing.StringFormat; $sf.Alignment = 'Far'
        $g.DrawString($v.Side, $PF.Side, (New-Object System.Drawing.SolidBrush $Col.Muted), (New-Object System.Drawing.RectangleF 110, 10, ($W - 126), 20), $sf)
        $bigColor = if ($v.Kind -eq 'nodata') { $Col.Muted } else { $Col.Text }
        $g.DrawString($v.Big, $PF.Big, (New-Object System.Drawing.SolidBrush $bigColor), 12, 27)

        # ползунок
        $x0 = 18.0; $tw = $W - 36.0; $ty = 70.0
        $g.FillPath((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(45, 200, 220, 240))), (New-RoundPath (New-Object System.Drawing.RectangleF $x0, $ty, $tw, 5) 2.5))
        if ($v.Kind -ne 'nodata') {
            $fx = $tw * $v.Progress
            if ($fx -ge 5) {
                $gb = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.RectangleF $x0, $ty, ([math]::Max(6.0, $fx)), 5), ([System.Drawing.Color]::FromArgb(120, $kc)), $kc, 0.0
                $g.FillPath($gb, (New-RoundPath (New-Object System.Drawing.RectangleF $x0, $ty, $fx, 5) 2.5))
            }
            $cx = $x0 + $fx
            $g.FillEllipse((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(60, $kc))), ($cx - 10), ($ty - 7.5), 20, 20)
            $g.FillEllipse((New-Object System.Drawing.SolidBrush $Col.Text), ($cx - 6), ($ty - 3.5), 12, 12)
            $g.FillEllipse((New-Object System.Drawing.SolidBrush $kc), ($cx - 3.5), ($ty - 1), 7, 7)
        }
    })
    $form.Controls.Add($p); $p
}
$rowStorm = New-Row 'БУРЯ' 50
$rowEmis  = New-Row 'ВЫБРОС' 148

function New-GlassButton([string]$text, [int]$x, [int]$y, [int]$w) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $text; $b.FlatStyle = 'Flat'; $b.ForeColor = $Col.Text
    $b.BackColor = A 140 '#0a1422'
    $b.FlatAppearance.BorderColor = A 255 '#3b5575'
    $b.FlatAppearance.MouseOverBackColor = A 200 '#16263d'
    $b.FlatAppearance.MouseDownBackColor = A 230 '#1e3350'
    $b.Size = New-Object System.Drawing.Size $w, 30; $b.Location = New-Object System.Drawing.Point $x, $y
    $b.Cursor = [System.Windows.Forms.Cursors]::Hand
    $form.Controls.Add($b); $b
}
# Ручная отметка бури — только в меню трея, на случай если прогноз разошёлся с игрой
function Set-ManualStorm {
    Set-StormAnchor ((Get-NowMs) - 20000) 'manual'
    $Settings.StormLastEnd = $null; Save-Settings
    $State.StormStartAt = Get-NowMs
    Update-UI
}
$lblSrc = New-Object System.Windows.Forms.Label
$lblSrc.Font = $Fonts.Small; $lblSrc.ForeColor = $Col.Muted; $lblSrc.BackColor = [System.Drawing.Color]::Transparent
$lblSrc.AutoSize = $false; $lblSrc.Size = New-Object System.Drawing.Size 206, 30; $lblSrc.TextAlign = 'MiddleLeft'
$lblSrc.Location = New-Object System.Drawing.Point 18, 248
$form.Controls.Add($lblSrc)

$btnSet = New-GlassButton 'Настройки ▾' 228 248 102
# Выход полностью (а не в трей)
$btnExit = New-GlassButton 'Выход' 336 248 68
$btnExit.FlatAppearance.MouseOverBackColor = A 210 '#5a1a22'
$btnExit.FlatAppearance.MouseDownBackColor = A 235 '#7a2230'
$btnExit.Add_Click({ Exit-App })
$btnSet.Add_Click({
    if ($form.ClientSize.Height -lt (S ($BaseH + 20))) { $form.ClientSize = New-Object System.Drawing.Size (S $FormW), (S ($BaseH + $SettingsH)); $btnSet.Text = 'Настройки ▴' }
    else { $form.ClientSize = New-Object System.Drawing.Size (S $FormW), (S $BaseH); $btnSet.Text = 'Настройки ▾' }
})

# ---------- настройки ----------
$sy = $BaseH + 4
$setPanel = New-Object System.Windows.Forms.Panel
$setPanel.BackColor = [System.Drawing.Color]::Transparent
$setPanel.Location = New-Object System.Drawing.Point 16, $sy; $setPanel.Size = New-Object System.Drawing.Size 388, ($SettingsH - 16)
$setDb.SetValue($setPanel, $true, $null)
$setPanel.Add_Paint({
    param($sender, $e)
    $e.Graphics.SmoothingMode = 'AntiAlias'
    $e.Graphics.ScaleTransform([float]$Sc, [float]$Sc)
    $lw = $sender.Width / $Sc; $lh = $sender.Height / $Sc
    $path = New-RoundPath (New-Object System.Drawing.RectangleF 0.5, 0.5, ($lw - 1.5), ($lh - 1.5)) 14
    $e.Graphics.FillPath((New-Object System.Drawing.SolidBrush (A 175 '#0a1422')), $path)
    $e.Graphics.DrawPath((New-Object System.Drawing.Pen $Col.CardEdge, 1), $path)
    $e.Graphics.DrawLine((New-Object System.Drawing.Pen (A 50 '#bfe3ff'), 1), 14, 82, $lw - 14, 82)
})
$form.Controls.Add($setPanel)

function Add-SLbl([string]$text, [int]$x, [int]$y, $color = $Col.Muted, $font = $Fonts.Ui) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $text; $l.ForeColor = $color; $l.Font = $font; $l.AutoSize = $true; $l.BackColor = [System.Drawing.Color]::Transparent
    $l.Location = New-Object System.Drawing.Point $x, $y
    $setPanel.Controls.Add($l); $l
}
function Add-Combo([string[]]$items, [string]$sel, [int]$x, [int]$y) {
    $c = New-Object System.Windows.Forms.ComboBox
    $c.DropDownStyle = 'DropDownList'; $c.FlatStyle = 'Flat'; $c.DrawMode = 'OwnerDrawFixed'
    $c.BackColor = $Col.Input; $c.ForeColor = $Col.Text; $c.ItemHeight = (S 18)
    $c.Size = New-Object System.Drawing.Size 66, 24; $c.Location = New-Object System.Drawing.Point $x, $y
    foreach ($i in $items) { [void]$c.Items.Add($i) }
    $c.Add_DrawItem({
        param($s, $e)
        if ($e.Index -lt 0) { return }
        $bg = if (($e.State -band [System.Windows.Forms.DrawItemState]::Selected) -and -not ($e.State -band [System.Windows.Forms.DrawItemState]::ComboBoxEdit)) { A 255 '#1e3350' } else { $Col.Input }
        $e.Graphics.FillRectangle((New-Object System.Drawing.SolidBrush $bg), $e.Bounds)
        $e.Graphics.DrawString([string]$s.Items[$e.Index], $s.Font, (New-Object System.Drawing.SolidBrush $Col.Text), ($e.Bounds.X + 3), ($e.Bounds.Y + 1))
    })
    $c.SelectedItem = $sel; if ($c.SelectedIndex -lt 0) { $c.SelectedIndex = 0 }
    $setPanel.Controls.Add($c); $c
}
function Add-Check([string]$text, [int]$x, [int]$y, [bool]$checked) {
    $c = New-Object System.Windows.Forms.CheckBox
    $c.Text = $text; $c.ForeColor = $Col.Text; $c.AutoSize = $true; $c.BackColor = [System.Drawing.Color]::Transparent
    $c.Location = New-Object System.Drawing.Point $x, $y; $c.Checked = $checked
    $setPanel.Controls.Add($c); $c
}
function Add-Input([int]$x, [int]$y, [int]$w, [string]$text, [bool]$secret) {
    $t = New-Object System.Windows.Forms.TextBox
    $t.BorderStyle = 'FixedSingle'; $t.BackColor = $Col.Input; $t.ForeColor = $Col.Text
    $t.Location = New-Object System.Drawing.Point $x, $y; $t.Size = New-Object System.Drawing.Size $w, 24
    if ($secret) { $t.UseSystemPasswordChar = $true }
    $t.Text = $text
    $setPanel.Controls.Add($t); $t
}

$lblLead = Add-SLbl 'Буря: предупредить за' 12 14
$cmbLead = Add-Combo @('2 мин','5 мин','10 мин','15 мин') "$([int]$Settings.StormLead) мин" 162 11
$cmbLead.Add_SelectedIndexChanged({ $Settings.StormLead = [int]($cmbLead.SelectedItem -replace '\D', ''); Save-Settings })
$lblThr = Add-SLbl 'Выброс: от' 240 14
$cmbThr = Add-Combo @('30%','50%','70%','90%','100%') "$([int]$Settings.Threshold)%" 314 11
$cmbThr.Add_SelectedIndexChanged({ $Settings.Threshold = [int]($cmbThr.SelectedItem -replace '\D', ''); Save-Settings; $State.Notified.chance = $null })

$StartupLnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'SZ Storm.lnk'
$chkAuto = Add-Check 'Запуск с Windows' 12 48 (Test-Path $StartupLnk)
$chkAuto.Add_CheckedChanged({
    try {
        if ($chkAuto.Checked) {
            $ws = New-Object -ComObject WScript.Shell
            $l = $ws.CreateShortcut($StartupLnk)
            $l.TargetPath = "$env:WINDIR\System32\wscript.exe"
            $l.Arguments = "`"$ScriptDir\Start SZ Storm.vbs`" -tray"
            $l.WorkingDirectory = $ScriptDir
            $l.IconLocation = "$env:WINDIR\System32\imageres.dll,96"
            $l.Save()
        } elseif (Test-Path $StartupLnk) { Remove-Item $StartupLnk -Force }
    } catch { [System.Windows.Forms.MessageBox]::Show("Не удалось: $($_.Exception.Message)") | Out-Null }
})
$chkUpd = Add-Check 'Автообновление' 166 48 ([bool]$Settings.AutoUpdate)
$chkUpd.Add_CheckedChanged({ $Settings.AutoUpdate = $chkUpd.Checked; Save-Settings; $Upd.Next = Get-Date; $Upd.Ready = $null })
[void](Add-SLbl "v$AppVersion" 334 51 $Col.Dim $Fonts.Small)
$btnTest = New-GlassButton 'Тест' 0 0 70
$form.Controls.Remove($btnTest); $setPanel.Controls.Add($btnTest); $btnTest.Location = New-Object System.Drawing.Point 306, 90; $btnTest.Height = 26
$btnTest.Add_Click({
    if ($State.SeasonOn) { Show-Alert 'Буря через 5 мин' 'Так выглядит уведомление SZ Storm. Начало ≈ 20:16.' 'storm' }
    else { Show-Alert 'Шанс выброса 75%' 'Так выглядит уведомление SZ Storm.' 'emis' }
})

# ---------- звук: переключатель и громкость ----------
function Add-Toggle([int]$x, [int]$y, [bool]$on, [scriptblock]$changed) {
    $tg = New-Object System.Windows.Forms.Panel
    $tg.Size = New-Object System.Drawing.Size 40, 22; $tg.Location = New-Object System.Drawing.Point $x, $y
    $tg.BackColor = [System.Drawing.Color]::Transparent; $tg.Cursor = [System.Windows.Forms.Cursors]::Hand
    $tg.Tag = @{ On = $on; Changed = $changed }
    $setDb.SetValue($tg, $true, $null)
    $tg.Add_Paint({
        param($sender, $e)
        $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.ScaleTransform([float]$Sc, [float]$Sc)
        $on = $sender.Tag.On
        $track = if ($on) { $Col.wait } else { A 90 '#c8dcf0' }
        $g.FillPath((New-Object System.Drawing.SolidBrush $track), (New-RoundPath (New-Object System.Drawing.RectangleF 1, 2, 37, 18) 9))
        $kx = if ($on) { 21.0 } else { 3.0 }
        $g.FillEllipse((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(70, 0, 0, 0))), $kx, 5.0, 14, 14)
        $g.FillEllipse((New-Object System.Drawing.SolidBrush $Col.Text), $kx, 4.0, 14, 14)
    })
    $tg.Add_Click({ param($sender) $sender.Tag.On = -not $sender.Tag.On; $sender.Invalidate(); & $sender.Tag.Changed $sender.Tag.On })
    $setPanel.Controls.Add($tg); $tg
}
function Add-Volume([int]$x, [int]$y, [int]$w, [string]$key, [System.Drawing.Color]$accent, $valLabel) {
    $vp = New-Object System.Windows.Forms.Panel
    $vp.Size = New-Object System.Drawing.Size $w, 22; $vp.Location = New-Object System.Drawing.Point $x, $y
    $vp.BackColor = [System.Drawing.Color]::Transparent; $vp.Cursor = [System.Windows.Forms.Cursors]::Hand
    $vp.Tag = @{ Key = $key; Accent = $accent; Drag = $false; Lbl = $valLabel }
    $setDb.SetValue($vp, $true, $null)
    $vp.Add_Paint({
        param($sender, $e)
        $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.ScaleTransform([float]$Sc, [float]$Sc)
        $lw = $sender.Width / $Sc; $x0 = 8.0; $tw = $lw - 16.0; $ty = 9.0
        $val = [int]$Settings[$sender.Tag.Key] / 100.0
        $ac = if ($Settings.Sound) { $sender.Tag.Accent } else { $Col.maint }
        $g.FillPath((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(45, 200, 220, 240))), (New-RoundPath (New-Object System.Drawing.RectangleF $x0, $ty, $tw, 4) 2))
        $fx = $tw * $val
        if ($fx -ge 4) { $g.FillPath((New-Object System.Drawing.SolidBrush $ac), (New-RoundPath (New-Object System.Drawing.RectangleF $x0, $ty, $fx, 4) 2)) }
        $cx = $x0 + $fx
        $g.FillEllipse((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(60, $ac))), ($cx - 9), ($ty - 7), 18, 18)
        $g.FillEllipse((New-Object System.Drawing.SolidBrush $Col.Text), ($cx - 6), ($ty - 4), 12, 12)
    })
    $setVal = {
        param($sender, $mx)
        $lw = $sender.Width / $Sc; $v = [math]::Round(100.0 * (($mx / $Sc) - 8.0) / ($lw - 16.0))
        $v = [int][math]::Max(0.0, [math]::Min(100.0, $v))
        $Settings[$sender.Tag.Key] = $v; $sender.Tag.Lbl.Text = "$v%"; $sender.Invalidate()
    }
    $vp.Tag.Set = $setVal
    $vp.Add_MouseDown({ param($sender, $e) $sender.Tag.Drag = $true; & $sender.Tag.Set $sender $e.X })
    $vp.Add_MouseMove({ param($sender, $e) if ($sender.Tag.Drag) { & $sender.Tag.Set $sender $e.X } })
    $vp.Add_MouseUp({
        param($sender, $e)
        $sender.Tag.Drag = $false; Save-Settings
        $k = if ($sender.Tag.Key -eq 'VolStorm') { 'Storm' } else { 'Emission' }
        Update-Sound $k
        if ($Settings.Sound) { Play-Sound $k }      # сразу слышно новую громкость
    })
    $setPanel.Controls.Add($vp); $vp
}

[void](Add-SLbl 'ЗВУК' 12 94 $Col.Text $Fonts.Label)
$lblSndState = Add-SLbl '' 104 93 $Col.Muted $Fonts.Ui
$tglSound = Add-Toggle 56 92 ([bool]$Settings.Sound) {
    param($on)
    $Settings.Sound = $on; Save-Settings
    $lblSndState.Text = if ($on) { 'включён' } else { 'выключен' }
    $volStorm.Invalidate(); $volEmis.Invalidate()
}
$lblSndState.Text = if ($Settings.Sound) { 'включён' } else { 'выключен' }
$lblSV = Add-SLbl 'Буря' 12 124
$lblVS = Add-SLbl "$([int]$Settings.VolStorm)%" 334 124 $Col.Muted
$volStorm = Add-Volume 76 122 252 'VolStorm' (C '#7dd3fc') $lblVS
$lblEV = Add-SLbl 'Выброс' 12 150
$lblVE = Add-SLbl "$([int]$Settings.VolEmis)%" 334 150 $Col.Muted
$volEmis = Add-Volume 76 148 252 'VolEmis' (C '#f87171') $lblVE


# Масштаб под DPI экрана: все элементы строились в координатах 96 dpi
if ($Sc -ne 1.0) { foreach ($ctl in @($form.Controls)) { $ctl.Scale((New-Object System.Drawing.SizeF ([float]$Sc), ([float]$Sc))) } }
$form.ClientSize = New-Object System.Drawing.Size (S $FormW), (S $BaseH)

# ---------- трей ----------
$tray = New-Object System.Windows.Forms.NotifyIcon
Set-AppIcon 'nodata' ''
$tray.Text = 'SZ Storm EU'
$tray.Visible = $true

function Show-Main { $form.Show(); $form.WindowState = 'Normal'; $form.ShowInTaskbar = $true; $form.Activate(); $form.BringToFront() }
$script:Quitting = $false
function Exit-App { $script:Quitting = $true; $tray.Visible = $false; $tray.Dispose(); $form.Close(); [System.Windows.Forms.Application]::Exit() }

$menu = New-Object System.Windows.Forms.ContextMenuStrip
$miOpen = $menu.Items.Add('Открыть'); $miOpen.Font = New-Object System.Drawing.Font $miOpen.Font, ([System.Drawing.FontStyle]::Bold)
$miOpen.Add_Click({ Show-Main })
$miMark = $menu.Items.Add('Отметить: буря началась сейчас'); $miMark.Add_Click({ Set-ManualStorm })
[void]$menu.Items.Add('-')
$miExit = $menu.Items.Add('Выход'); $miExit.Add_Click({ Exit-App })
$tray.ContextMenuStrip = $menu
$tray.Add_MouseClick({ param($s, $e) if ($e.Button -eq 'Left') { Show-Main } })
$tray.Add_BalloonTipClicked({ Show-Main })

$form.Add_FormClosing({
    param($s, $e)
    if (-not $script:Quitting -and $e.CloseReason -eq 'UserClosing') {
        $e.Cancel = $true; $form.Hide()
        if (-not $Settings.HintShown) {
            $Settings.HintShown = $true; Save-Settings
            Show-Alert 'SZ Storm свернулся в трей' 'Уведомления продолжат приходить. Выход — ПКМ по иконке.' 'info'
        }
    }
})

$toast = New-Object SZToast2
$toast.Add_BodyClick({ Show-Main })
# ---------- звуки уведомлений (синтез, без файлов) ----------
if (-not ('SZSound6' -as [type])) {
Add-Type -TypeDefinition @"
using System; using System.IO; using System.Text;
public static class SZSound6 {
    const int SR = 44100;
    static double Bell(double t, double f, double decay) {
        if (t < 0) return 0;
        double env = Math.Min(1.0, t / 0.004) * Math.Exp(-t * decay);
        double w = 2 * Math.PI * t;
        return env * (Math.Sin(w * f) + 0.22 * Math.Sin(w * f * 2.01) * Math.Exp(-t * 6) + 0.08 * Math.Sin(w * f * 3.98) * Math.Exp(-t * 10));
    }
    // громкость: умножить 16-битные отсчёты блока data
    public static byte[] Scale(byte[] w, double g) {
        byte[] o = (byte[])w.Clone(); int p = 12;
        while (p + 8 <= o.Length) {
            string id = Encoding.ASCII.GetString(o, p, 4); int sz = BitConverter.ToInt32(o, p + 4);
            if (id == "data") {
                int end = Math.Min(o.Length, p + 8 + sz);
                for (int i = p + 8; i + 1 < end; i += 2) {
                    int v = (int)Math.Round(BitConverter.ToInt16(o, i) * g); v = Math.Max(-32768, Math.Min(32767, v));
                    o[i] = (byte)(v & 0xff); o[i + 1] = (byte)((v >> 8) & 0xff);
                }
                break;
            }
            p += 8 + sz + (sz & 1);
        }
        return o;
    }
    static byte[] Wav(double[] s, double peak) {
        double m = 1e-9; foreach (double v in s) m = Math.Max(m, Math.Abs(v));
        int fade = SR / 20;
        MemoryStream ms = new MemoryStream(); BinaryWriter bw = new BinaryWriter(ms);
        bw.Write(0x46464952); bw.Write(36 + s.Length * 2); bw.Write(0x45564157);
        bw.Write(0x20746d66); bw.Write(16); bw.Write((short)1); bw.Write((short)1); bw.Write(SR); bw.Write(SR * 2); bw.Write((short)2); bw.Write((short)16);
        bw.Write(0x61746164); bw.Write(s.Length * 2);
        for (int i = 0; i < s.Length; i++) {
            double g = i > s.Length - fade ? (s.Length - i) / (double)fade : 1.0;
            bw.Write((short)(s[i] / m * peak * g * 32767));
        }
        bw.Flush(); return ms.ToArray();
    }
    // Буря: тихий порыв ветра — быстро нарастает и долго, естественно стихает
    public static byte[] Storm() {
        double D = 2.0; int n = (int)(SR * D); double[] s = new double[n]; Random r = new Random(11);
        double x1 = 0, x2 = 0, y1 = 0, y2 = 0, lp = 0, lp2 = 0;
        for (int i = 0; i < n; i++) {
            double t = i / (double)SR, u = t / D;
            double env = u < 0.25 ? Math.Pow(Math.Sin(Math.PI / 2 * u / 0.25), 2) : Math.Pow(Math.Cos(Math.PI / 2 * (u - 0.25) / 0.75), 2.2);
            double f = 320 + 300 * env + 35 * Math.Sin(2 * Math.PI * 1.6 * t);   // стихая, ветер и «опускается»
            double q = 8, w0 = 2 * Math.PI * f / SR, al = Math.Sin(w0) / (2 * q), a0 = 1 + al;
            double x = r.NextDouble() * 2 - 1;
            double y = (al * x - al * x2 + 2 * Math.Cos(w0) * y1 - (1 - al) * y2) / a0;
            x2 = x1; x1 = x; y2 = y1; y1 = y;
            lp += 0.05 * (x - lp); lp2 += 0.05 * (lp - lp2);
            s[i] = env * (y + lp2 * 0.6);
        }
        return Wav(s, 0.075);
    }
    // Выброс: плотный треск счётчика — пачки щелчков через 4–5 мс, звон ~2.5–3 кГц, паузы между пачками
    public static byte[] Emission() {
        int n = (int)(SR * 1.3); double[] s = new double[n]; Random r = new Random(42);
        double tc = 0.015;
        while (tc < 1.2) {
            int group = 1 + (int)(-Math.Log(1 - r.NextDouble()) * 4.5);
            for (int g = 0; g < group && tc < 1.2; g++) {
                int st = (int)(tc * SR);
                double amp = 0.45 + 0.55 * r.NextDouble(), f = 2350 + 900 * r.NextDouble(), ph = r.NextDouble() * 0.6;
                for (int k = 0; k < SR / 60 && st + k < n; k++) {
                    double d = k / (double)SR;
                    double ring = Math.Sin(2 * Math.PI * f * d + ph) * Math.Exp(-d * 850);
                    double low = Math.Sin(2 * Math.PI * 260 * d) * Math.Exp(-d * 380) * 0.45;
                    double nz = (r.NextDouble() * 2 - 1) * Math.Exp(-d * 2500) * 0.35;
                    double att = Math.Min(1.0, k / 3.0);
                    s[st + k] += amp * att * (ring + low + nz);
                }
                tc += 0.0038 + 0.0015 * r.NextDouble();
            }
            double pause = r.NextDouble() < 0.15 ? 0.09 + 0.12 * r.NextDouble() : 0.008 + -Math.Log(1 - r.NextDouble()) * 0.022;
            tc += pause;
        }
        // убрать постоянную составляющую
        double hp = 0, prev = 0; for (int i = 0; i < n; i++) { hp = 0.995 * (hp + s[i] - prev); prev = s[i]; s[i] = hp; }
        return Wav(s, 0.10);
    }
}
"@
}
$Snd = @{}; $SndSrc = @{}
foreach ($k in 'Storm', 'Emission') {
    try {
        # свой звук: storm.wav / emission.wav рядом с приложением заменяет встроенный
        $own = Join-Path $ScriptDir ($k.ToLower() + '.wav')
        $SndSrc[$k] = if (Test-Path $own) { [IO.File]::ReadAllBytes($own) } else { [SZSound6]::$k() }
    } catch { $SndSrc[$k] = [SZSound6]::$k() }
}
function Get-Vol([string]$k) { if ($k -eq 'Storm') { [int]$Settings.VolStorm } else { [int]$Settings.VolEmis } }
function Update-Sound([string]$k) {
    try {
        $g = (Get-Vol $k) / 50.0     # 50% = исходная громкость, 100% = вдвое громче
        $pl = New-Object System.Media.SoundPlayer (New-Object System.IO.MemoryStream (,[SZSound6]::Scale($SndSrc[$k], $g)))
        $pl.Load(); $Snd[$k] = $pl
    } catch {}
}
Update-Sound 'Storm'; Update-Sound 'Emission'
function Play-Sound([string]$k) {
    if ((Get-Vol $k) -le 0) { return }
    $pl = $Snd[$k]
    if ($pl) { try { $pl.Play() } catch { [System.Media.SystemSounds]::Asterisk.Play() } } else { [System.Media.SystemSounds]::Asterisk.Play() }
}
function Play-Alert([string]$type) { if ($type -eq 'emis') { Play-Sound 'Emission' } else { Play-Sound 'Storm' } }
$AlertQueue = New-Object System.Collections.Queue
function Show-Alert([string]$title, [string]$msg, [string]$type = 'info') {
    if ($toast.Visible -and $type -ne 'info') { $AlertQueue.Enqueue(@($title, $msg, $type)); return }
    switch ($type) {
        'storm'     { $c = C '#7dd3fc'; $k = 0; $sec = 9 }
        'stormlive' { $c = C '#60a5fa'; $k = 0; $sec = 12 }
        'emis'      { $c = C '#f87171'; $k = 1; $sec = 12 }
        default     { $c = C '#34d399'; $k = 2; $sec = 6 }
    }
    $toast.Pop($title, $msg, $c, $k, $sec)
    if ($Settings.Sound -and $type -ne 'info') { Play-Alert $type }
}

# Значок: снежинка — спокойно, минуты — скоро буря, красная снежинка — буря, радиация — выброс
function Update-Tray($sv, $ev) {
    $num = ''
    $look = if ($ev.Live) { 'emis' }
            elseif ($sv.Live) { 'storm' }
            elseif ($sv.Kind -eq 'soon' -and $sv.Next) { $num = "$([int][math]::Max(1.0, [math]::Ceiling(($sv.Next - (Get-NowMs)) / 60000)))"; 'soon' }
            elseif ($ev.Kind -in 'warm','soon' -and $ev.Pct -ge [int]$Settings.Threshold) { 'risk' }
            elseif (-not $State.SeasonOn) { if ($ev.Kind -eq 'nodata') { 'nodatarad' } else { 'calmrad' } }
            elseif ($sv.Kind -eq 'nodata' -and $ev.Kind -eq 'nodata') { 'nodata' }
            else { 'calm' }
    $key = "$look|$num"
    if ($State.TrayKey -ne $key) { Set-AppIcon $look $num; $State.TrayKey = $key }
    $t = if ($State.SeasonOn) { "Буря: $($sv.Big)`nВыброс: $($ev.Big)" } else { "Выброс: $($ev.Big)" }
    if ($t.Length -gt 63) { $t = $t.Substring(0, 63) }
    $tray.Text = $t
}

function Test-Alerts($sv, $ev) {
    $now = Get-NowMs
    if ($sv.Live) {
        if ($now - $State.StormStartAt -gt 3600000) {
            $State.StormStartAt = $now
            $pre = if ($sv.Approx) { 'По прогнозу буря' } else { 'Буря' }
            Show-Alert 'Буря началась' "$pre идёт — около 30 минут холода." 'stormlive'
        }
    } elseif ($sv.Next -and $sv.Kind -eq 'soon') {
        if ($now - $State.StormWarnAt -gt 2400000) {
            $State.StormWarnAt = $now
            $approx = if ($sv.Approx) { '≈ ' } else { '' }
            Show-Alert "Буря через $(Format-Short (($sv.Next - $now) / 1000))" "Начало $approx$(Format-Local $sv.Next). Готовь защиту от холода." 'storm'
        }
    }
    if ($ev.Key) {
        if ($ev.Live) {
            if ("$($State.Notified.start)" -ne "$($State.Start)") {
                $State.Notified.start = $State.Start
                Show-Alert 'Выброс начался' 'Беги в укрытие! Урон через ~2 минуты.' 'emis'
            }
        } elseif ($ev.Kind -ne 'maint' -and $ev.Pct -ge [int]$Settings.Threshold) {
            if ($State.Notified.chance -ne $ev.Key) {
                $State.Notified.chance = $ev.Key
                Show-Alert "Шанс выброса $($ev.Pct)%" 'Выброс может начаться в ближайшие 10 минут.' 'emis'
            }
        }
    }
}

# Вид окна: с бурями (зимнее событие) или только с выбросами
function Set-SeasonLayout([bool]$on) {
    $open = $form.ClientSize.Height -gt (S ($BaseH + 20))
    $script:BaseH = if ($on) { 290 } else { 192 }; $script:SettingsH = if ($on) { 200 } else { 174 }
    $form.SuspendLayout()
    foreach ($c in $rowStorm, $lblLead, $cmbLead, $lblSV, $lblVS, $volStorm) { $c.Visible = $on }
    $miMark.Visible = $on
    $rowEmis.Top = S $(if ($on) { 148 } else { 50 })
    foreach ($c in $lblSrc, $btnSet, $btnExit) { $c.Top = S ($BaseH - 42) }
    $setPanel.Top = S ($BaseH + 4); $setPanel.Height = S ($SettingsH - 16)
    $lblThr.Left = S $(if ($on) { 240 } else { 12 }); $lblThr.Text = if ($on) { 'Выброс: от' } else { 'Предупредить при шансе выброса от' }
    $lblEV.Top = S $(if ($on) { 150 } else { 124 }); $lblVE.Top = $lblEV.Top; $volEmis.Top = S $(if ($on) { 148 } else { 122 })
    $old = $form.BackgroundImage
    $form.BackgroundImage = if ($on) { New-Background $FormW ($BaseH + $SettingsH) $BaseH } else { New-BackgroundZone $FormW ($BaseH + $SettingsH) $BaseH }
    if ($old) { $old.Dispose() }
    $form.ClientSize = New-Object System.Drawing.Size (S $FormW), (S $(if ($open) { $BaseH + $SettingsH } else { $BaseH }))
    $form.ResumeLayout(); $setPanel.Invalidate($true); $form.Invalidate($true)
}
function Update-Season {
    $on = Test-StormSeason
    if ($on -ne $State.SeasonOn) { $State.SeasonOn = $on; Set-SeasonLayout $on }
    if ($Settings.SeasonOn -ne $on) {
        $first = $null -eq $Settings.SeasonOn
        $Settings.SeasonOn = $on; Save-Settings
        if (-not $first) {
            if ($on) { Show-Alert 'Бури вернулись' 'Снова показываю и бури, и выбросы.' 'info' }
            else { Show-Alert 'Зимнее событие закончилось' 'Бурь больше нет, теперь показываю только выбросы.' 'info' }
        }
    }
}

function Update-UI {
    Update-Season
    $sv = Get-StormView; $ev = Get-EmissionView
    if ($form.Visible) { $rowStorm.Invalidate(); $rowEmis.Invalidate() }
    if ($State.LunarOk -or $State.SzmapOk) {
        $conn.ForeColor = $Col.wait
        $conn.Text = if ($State.StormOk -or -not $State.SeasonOn) { '● онлайн' } else { '● онлайн · буря по прогнозу' }
    } elseif ($State.AnyFetch) { $conn.ForeColor = $Col.live; $conn.Text = '● нет связи' }

    $lblSrc.Text = if (-not $State.SeasonOn) { "Выбросы: szmap.ru
и lunar-zone.com" }
                   elseif ($State.StormOk) { "Бури: lunar-zone.com`nданные игры" }
                   elseif (-not $sv.Approx) { "Бури: последняя подтверждённая буря`nдальше — по расписанию" }
                   else { "Бури: авто по времени выброса`nпервая ~5 мин после него, ±3 мин" }

    Update-Tray $sv $ev
    Test-Alerts $sv $ev
}

# ---------- автообновление ----------
# Адрес по номеру репозитория: не сломается при смене ника, и чужой репозиторий с тем же именем не подставить
$UpdApi  = 'https://api.github.com/repositories/1503670807/releases/latest'
$UpdFrom = 'https://github.com/'
$UpdDir  = Join-Path $ScriptDir 'update'
$UpdScript = {
    param($api, $from, $cur, $dir)
    $ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $h = @{ 'User-Agent' = 'SZStormNotifier' }
    $r = Invoke-RestMethod -Uri $api -TimeoutSec 15 -Headers $h
    if ("$($r.tag_name)" -notmatch '^v(\d+\.\d+\.\d+)$') { return }
    $ver = $Matches[1]
    if ([version]$ver -le [version]$cur) { return }
    $badFile = Join-Path $dir 'bad.txt'
    if ((Test-Path $badFile) -and ([IO.File]::ReadAllText($badFile).Trim() -eq $ver)) { return }
    $a = @($r.assets | Where-Object { $_.name -eq 'SZ-Storm.zip' })[0]
    if (-not $a -or -not "$($a.browser_download_url)".StartsWith($from) -or "$($a.digest)" -notmatch '^sha256:([0-9a-fA-F]{64})$') { return }
    $sha = $Matches[1]
    $new = Join-Path $dir 'new'; if (Test-Path $new) { Remove-Item $new -Recurse -Force }
    [void](New-Item -ItemType Directory -Force $new)
    $zip = Join-Path $dir 'new.zip'
    Invoke-WebRequest -Uri $a.browser_download_url -OutFile $zip -TimeoutSec 60 -Headers $h -UseBasicParsing
    if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $sha) { Remove-Item $zip -Force; return }
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    $z = [IO.Compression.ZipFile]::OpenRead($zip)
    try {
        foreach ($n in 'SZStorm.ps1', 'Start SZ Storm.vbs') {
            $e = @($z.Entries | Where-Object { $_.Name -eq $n -or $_.FullName.EndsWith("\$n") })
            if ($e.Count -ne 1) { return }
            [IO.Compression.ZipFileExtensions]::ExtractToFile($e[0], (Join-Path $new $n), $true)
        }
    } finally { $z.Dispose() }
    Remove-Item $zip -Force
    # скрипт целый и это действительно та версия, которая обещана
    $err = $null; $app = Join-Path $new 'SZStorm.ps1'
    [void][Management.Automation.Language.Parser]::ParseFile($app, [ref]$null, [ref]$err)
    if ($err.Count -or -not [IO.File]::ReadAllText($app).Contains("`$AppVersion = '$ver'")) { return }
    $ver
}
# Отдельный процесс: ждёт выхода приложения, меняет файлы, запускает новую версию; если та не ожила — возвращает старую
$UpdHelper = @"
param([int]`$AppPid, [string]`$Dir, [string]`$New, [string]`$Tray)
`$u = Join-Path `$Dir 'update'; `$files = 'SZStorm.ps1', 'Start SZ Storm.vbs'
function Start-App { `$a = '"' + (Join-Path `$Dir 'Start SZ Storm.vbs') + '"'; if (`$Tray -eq '1') { `$a += ' -tray' }; Start-Process "`$env:WINDIR\System32\wscript.exe" -ArgumentList `$a -WorkingDirectory `$Dir }
Wait-Process -Id `$AppPid -Timeout 30 -ErrorAction SilentlyContinue
if (Get-Process -Id `$AppPid -ErrorAction SilentlyContinue) { return }
`$bk = Join-Path `$u 'backup'; [void](New-Item -ItemType Directory -Force `$bk)
`$good = `$false
try {
    `$ErrorActionPreference = 'Stop'
    foreach (`$f in `$files) { Copy-Item (Join-Path `$Dir `$f) `$bk -Force }
    foreach (`$f in 'ok.txt', 'fail.txt') { Remove-Item (Join-Path `$u `$f) -Force -ErrorAction SilentlyContinue }
    [IO.File]::WriteAllText((Join-Path `$u 'pending.txt'), `$New)
    foreach (`$f in `$files) { Copy-Item (Join-Path `$u "new\`$f") `$Dir -Force }
    Start-App
    `$sw = [Diagnostics.Stopwatch]::StartNew(); `$ok = Join-Path `$u 'ok.txt'
    while (-not `$good -and -not (Test-Path (Join-Path `$u 'fail.txt')) -and `$sw.Elapsed.TotalSeconds -lt 90) { Start-Sleep -Milliseconds 500; `$good = (Test-Path `$ok) -and ((Get-Content `$ok -Raw).Trim() -eq `$New) }
} catch {}
`$ErrorActionPreference = 'Continue'
if (-not `$good) {
    `$me = Join-Path `$Dir 'SZStorm.ps1'
    Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { `$_.CommandLine -and `$_.CommandLine.Contains(`$me) } | ForEach-Object { Stop-Process -Id `$_.ProcessId -Force; Wait-Process -Id `$_.ProcessId -Timeout 10 -ErrorAction SilentlyContinue }
    foreach (`$f in `$files) { if (Test-Path (Join-Path `$bk `$f)) { Copy-Item (Join-Path `$bk `$f) `$Dir -Force } }
    [IO.File]::WriteAllText((Join-Path `$u 'bad.txt'), `$New); Remove-Item (Join-Path `$u 'pending.txt') -Force -ErrorAction SilentlyContinue
    Start-App
}
Remove-Item (Join-Path `$u 'new') -Recurse -Force -ErrorAction SilentlyContinue
"@
# Ошибка в работе окна: без системного окошка, запись в error.log. Сразу после обновления — сигнал вернуть прежнюю версию
[System.Windows.Forms.Application]::add_ThreadException({
    param($sender, $e)
    try {
        $log = Join-Path $ScriptDir 'error.log'
        if ((Test-Path $log) -and (Get-Item $log).Length -gt 200KB) { Remove-Item $log -Force }
        [IO.File]::AppendAllText($log, "$(Get-Date -Format 'dd.MM.yyyy HH:mm:ss') v$AppVersion $($e.Exception.Message)`r`n$($e.Exception.ErrorRecord.InvocationInfo.PositionMessage)`r`n")
        if (Test-Path (Join-Path $UpdDir 'pending.txt')) { [IO.File]::WriteAllText((Join-Path $UpdDir 'fail.txt'), $AppVersion); Exit-App }
    } catch {}
})
$Upd = @{ Job = $null; Handle = $null; Next = (Get-Date).AddSeconds(10); Ready = $null; Ticks = 0; Confirm = $null }
# не перезапускаться перед бурей, во время бури или выброса и пока на экране уведомление
function Test-UpdateMoment { (-not $toast.Visible) -and (-not $AlertQueue.Count) -and ("$($State.TrayKey)" -in 'calm|', 'nodata|', 'calmrad|', 'nodatarad|') }
function Update-App {
    # первый запуск после обновления: показать уведомление и подтвердить, что новая версия жива
    $Upd.Ticks++
    $pend = Join-Path $UpdDir 'pending.txt'
    if ($Upd.Ticks -eq 4 -and (Test-Path $pend)) {
        $Upd.Confirm = [IO.File]::ReadAllText($pend).Trim()
        Show-Alert 'SZ Storm обновился' "Теперь стоит версия $AppVersion." 'info'
    } elseif ($Upd.Confirm -and $Upd.Ticks -ge 6 -and $toast.Visible) {
        if ($Upd.Confirm -eq $AppVersion) { [IO.File]::WriteAllText((Join-Path $UpdDir 'ok.txt'), $AppVersion) }
        Remove-Item $pend -Force -ErrorAction SilentlyContinue; $Upd.Confirm = $null
    }
    if (-not $Settings.AutoUpdate) { return }
    if ($Upd.Job) {
        if (-not $Upd.Handle.IsCompleted) { return }
        try { $v = @($Upd.Job.EndInvoke($Upd.Handle))[-1]; if ($v) { $Upd.Ready = "$v" } } catch {}
        $Upd.Job.Dispose(); $Upd.Job = $null
    }
    if ($Upd.Ready) {
        if (-not (Test-UpdateMoment)) { return }
        $ver = $Upd.Ready; $Upd.Ready = $null
        try {
            $hp = Join-Path $UpdDir 'apply.ps1'; [IO.File]::WriteAllText($hp, $UpdHelper, (New-Object Text.UTF8Encoding $true))
            $tr = if ($form.Visible) { '0' } else { '1' }
            Start-Process powershell.exe -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$hp`" -AppPid $PID -Dir `"$ScriptDir`" -New $ver -Tray $tr"
            Exit-App
        } catch {}
        return
    }
    if ((Get-Date) -ge $Upd.Next) {
        $Upd.Next = (Get-Date).AddHours(3)
        $ps = [PowerShell]::Create(); [void]$ps.AddScript($UpdScript).AddArgument($UpdApi).AddArgument($UpdFrom).AddArgument($AppVersion).AddArgument($UpdDir)
        $Upd.Job = $ps; $Upd.Handle = $ps.BeginInvoke()
    }
}

# ---------- таймер ----------
$uiTimer = New-Object System.Windows.Forms.Timer
$uiTimer.Interval = 1000
$uiTimer.Add_Tick({
    if ($script:ShowEvent.WaitOne(0)) { Show-Main }
    [void](Complete-Fetch)
    if ($AlertQueue.Count -and -not $toast.Visible) { $q = $AlertQueue.Dequeue(); Show-Alert $q[0] $q[1] $q[2] }
    if (((Get-Date) - $State.LastFetch).TotalSeconds -ge 20) { Start-Fetch }
    Update-UI
    Update-App
})

Start-Fetch
if ((Get-StormView).Live) { $State.StormStartAt = Get-NowMs }

if ($ShotIdx -ge 0) {
    $deadline = (Get-Date).AddSeconds(40)
    while (-not (Complete-Fetch) -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 200 }
    $form.Show()
    if ($args -contains '-open') { $form.ClientSize = New-Object System.Drawing.Size (S $FormW), (S ($BaseH + $SettingsH)) }
    Update-UI; [System.Windows.Forms.Application]::DoEvents()
    $bmp = New-Object System.Drawing.Bitmap $form.Width, $form.Height
    $form.DrawToBitmap($bmp, (New-Object System.Drawing.Rectangle 0, 0, $form.Width, $form.Height))
    $bmp.Save($args[$ShotIdx + 1]); $tray.Visible = $false; $tray.Dispose(); return
}

$uiTimer.Start()
if (-not $TrayMode) { $form.Show() }
[System.Windows.Forms.Application]::Run()
