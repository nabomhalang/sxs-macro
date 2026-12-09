# 소드 x 스태프 · 일일 던전(해신궁 유적·어려움) 도움 매크로 v2
# 화면을 찍어서 아는 버튼이 보일 때만 누른다. 모르는 화면에서는 아무것도 안 누른다.
#   목록 → 해신궁 유적 카드 / 던전 화면 → 매칭 / 매칭 성공 → 수락
#   전투 준비 → 준비 / 로비 맵 → 노란 칸 투표 / 결과 화면 → 나가기(<)
# 사람처럼: 버튼 안 아무 데나(가운데 쪽으로 몰리게) · 누르는 시간 매번 다름 · 반응 0.4~4초
#           가끔 멍때림 · 화면 보는 간격 들쭉날쭉 · 준비/로비는 가끔 안 누름 · 몇 바퀴마다 쉼
# 멈추기: 이 창에서 Ctrl+C, 창 닫기, 또는 stop.bat
param(
    [int]$MaxCycles = 0,          # 0 = 끝없이
    [double]$MaxHours = 0,        # 0 = 시간 제한 없음
    [int]$IdleLimitMin = 10,      # 아는 화면이 이만큼 안 나오면 멈춤
    [switch]$NoBreaks,            # 쉬는 시간 끄기
    [switch]$NoThumbs,            # 결과 화면 따봉 끄기
    [switch]$SaveFrames,          # 찍은 화면을 frames 폴더에 저장 (확인용)
    [int]$Index = 0,              # LD플레이어 인스턴스 번호
    [string]$LdDir = 'C:\LDPlayer\LDPlayer9',
    [switch]$Probe,               # 한 장만 찍어서 점수만 보여 주고 끝 (누르지 않음)
    [string]$ProbeFile = ''       # Probe 때 찍는 대신 이 그림 파일로 시험
)
$ErrorActionPreference = 'Stop'
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$LdExe = Join-Path $LdDir 'ld.exe'
$LogFile = Join-Path $Here 'macro.log'
$StopFile = Join-Path $Here 'STOP'
$FrameDir = Join-Path $Here 'frames'
$StatusFile = Join-Path $Here 'status.json'

Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
public static class SxsMatch {
    static byte[] Raw(Bitmap b, Rectangle r, out int stride) {
        BitmapData d = b.LockBits(r, ImageLockMode.ReadOnly, PixelFormat.Format24bppRgb);
        try {
            stride = d.Stride;
            byte[] buf = new byte[d.Stride * r.Height];
            Marshal.Copy(d.Scan0, buf, 0, buf.Length);
            return buf;
        } finally { b.UnlockBits(d); }
    }
    // 화면의 (x, y) 자리와 기준 그림의 평균 색 차이 (0 = 똑같음)
    public static double Diff(Bitmap frame, Bitmap tpl, int x, int y) {
        if (x < 0 || y < 0 || x + tpl.Width > frame.Width || y + tpl.Height > frame.Height) return 999;
        int sf, st;
        byte[] f = Raw(frame, new Rectangle(x, y, tpl.Width, tpl.Height), out sf);
        byte[] t = Raw(tpl, new Rectangle(0, 0, tpl.Width, tpl.Height), out st);
        long sum = 0; int w3 = tpl.Width * 3;
        for (int j = 0; j < tpl.Height; j++)
            for (int i = 0; i < w3; i++)
                sum += Math.Abs(f[j * sf + i] - t[j * st + i]);
        return (double)sum / (w3 * tpl.Height);
    }
    // 상자 안에서 col 색(±tol)인 덩어리들의 가운데를 위에서부터 돌려준다 (x, y, 크기)
    public static List<int[]> Clusters(Bitmap frame, Rectangle box, int cr, int cg, int cb, int tol, int step, int minCells) {
        int sf;
        byte[] f = Raw(frame, box, out sf);
        int gw = box.Width / step + 1, gh = box.Height / step + 1;
        bool[,] on = new bool[gw, gh];
        for (int gy = 0; gy < gh; gy++)
            for (int gx = 0; gx < gw; gx++) {
                int x = gx * step, y = gy * step;
                if (x >= box.Width || y >= box.Height) continue;
                int o = y * sf + x * 3; // BGR
                if (Math.Abs(f[o + 2] - cr) <= tol && Math.Abs(f[o + 1] - cg) <= tol && Math.Abs(f[o] - cb) <= tol) on[gx, gy] = true;
            }
        bool[,] seen = new bool[gw, gh];
        List<int[]> res = new List<int[]>();
        for (int gy = 0; gy < gh; gy++)
            for (int gx = 0; gx < gw; gx++) {
                if (!on[gx, gy] || seen[gx, gy]) continue;
                Stack<int[]> s = new Stack<int[]>();
                s.Push(new int[] { gx, gy }); seen[gx, gy] = true;
                long sx = 0, sy = 0; int n = 0;
                while (s.Count > 0) {
                    int[] a = s.Pop(); sx += a[0]; sy += a[1]; n++;
                    for (int dx = -2; dx <= 2; dx++)
                        for (int dy = -2; dy <= 2; dy++) {
                            int nx = a[0] + dx, ny = a[1] + dy;
                            if (nx < 0 || ny < 0 || nx >= gw || ny >= gh) continue;
                            if (on[nx, ny] && !seen[nx, ny]) { seen[nx, ny] = true; s.Push(new int[] { nx, ny }); }
                        }
                }
                if (n >= minCells) res.Add(new int[] { box.X + (int)(sx * step / n), box.Y + (int)(sy * step / n), n });
            }
        res.Sort((p, q) => p[1].CompareTo(q[1]));
        return res;
    }
}
'@

# 기준 그림 자리 (900x1600 세로 화면)
$Pos = @{
    title       = @(40, 40)
    list_card   = @(300, 745)
    match_btn   = @(480, 1345)
    cancel_btn  = @(480, 1345)
    accept_btn  = @(470, 1348)
    decline_btn = @(70, 1348)
    result_btn  = @(460, 1490)
    back_btn    = @(20, 1484)
    ready_btn   = @(300, 1170)
    lobby_title = @(340, 372)
}
$T = @{}
foreach ($n in $Pos.Keys) { $T[$n] = New-Object Drawing.Bitmap (Join-Path $Here "ref\$n.png") }
$Thr = 6

# 결과 화면 따봉: 네 칸 중 아직 안 누른 흰 따봉 버튼 (내 칸에는 버튼이 없음)
$ThumbTpl = New-Object Drawing.Bitmap (Join-Path $Here 'ref\thumb_off.png')
$ThumbSlots = @(@(103, 1010), @(305, 1010), @(507, 1010), @(710, 1010))
function Get-ThumbBoxes($bmp) {
    $res = @()
    foreach ($sl in $ThumbSlots) {
        if ([SxsMatch]::Diff($bmp, $ThumbTpl, $sl[0], $sl[1]) -le 15) {
            $res += , @($sl[0], ($sl[1] + 2), ($sl[0] + 87), ($sl[1] + 29))
        }
    }
    return , $res
}

# Box = 누를 수 있는 버튼 테두리 (x0, y0, x1, y1). 위에서부터 먼저 맞는 화면 하나만 고른다.
# Kind: must = 꼭 누름 / maybe = 가끔 안 누름 / wait = 안 누르고 기다림
$States = @(
    @{ Name = 'result';   Need = @('result_btn', 'back_btn');    Kind = 'must';  Box = @(28, 1492, 150, 1552);   After = 4000; Say = '결과 화면 → 나가기' },
    @{ Name = 'accept';   Need = @('accept_btn', 'decline_btn'); Kind = 'must';  Box = @(490, 1350, 820, 1402);  After = 2500; Say = '매칭 성공 → 수락' },
    @{ Name = 'prep';     Need = @('ready_btn');                 Kind = 'maybe'; Box = @(290, 1160, 610, 1226);  After = 2500; Say = '전투 준비 → 준비' },
    @{ Name = 'lobby';    Need = @('lobby_title');               Kind = 'maybe'; Box = $null;                    After = 2500; Say = '로비 맵 → 투표' },
    @{ Name = 'ready';    Need = @('title', 'match_btn');        Kind = 'must';  Box = @(500, 1348, 860, 1398);  After = 3000; Say = '던전 화면 → 매칭' },
    @{ Name = 'list';     Need = @('title', 'list_card');        Kind = 'must';  Box = @(160, 690, 740, 930);    After = 2500; Say = '목록 → 해신궁 유적' },
    @{ Name = 'matching'; Need = @('cancel_btn');                Kind = 'wait';  Box = $null;                    After = 0;    Say = '매칭 기다리는 중' }
)

$Rng = New-Object System.Random
function Get-Gauss([double]$mean, [double]$sd) {
    $u1 = 1.0 - $Rng.NextDouble(); $u2 = $Rng.NextDouble()
    return $mean + $sd * [Math]::Sqrt(-2.0 * [Math]::Log($u1)) * [Math]::Cos(2.0 * [Math]::PI * $u2)
}
function Get-LogNormal([double]$median, [double]$sigma, [double]$min, [double]$max) {
    $v = $median * [Math]::Exp((Get-Gauss 0 1) * $sigma)
    return [Math]::Min($max, [Math]::Max($min, $v))
}
function Get-Uniform([double]$a, [double]$b) { return $a + ($b - $a) * $Rng.NextDouble() }

function Log([string]$m) {
    $line = (Get-Date -Format 'MM-dd HH:mm:ss') + '  ' + $m
    Write-Host $line
    Add-Content -LiteralPath $LogFile -Value $line -Encoding UTF8
}

# 창(gui.ps1)이 읽는 상태 파일
$script:BreakUntil = ''
function Write-Status([string]$state) {
    try {
        $o = [ordered]@{
            state      = $state
            cycles     = $cycles
            nextBreak  = $nextBreak
            breaks     = (-not $NoBreaks)
            breakUntil = $script:BreakUntil
            started    = $started.ToString('o')
            updated    = (Get-Date).ToString('o')
            pid        = $PID
        }
        $tmp = $StatusFile + '.tmp'
        [IO.File]::WriteAllText($tmp, ($o | ConvertTo-Json -Compress), (New-Object Text.UTF8Encoding $false))
        Move-Item -LiteralPath $tmp -Destination $StatusFile -Force
    } catch {}
}

# ld.exe 는 한 번에 하나만 부른다 (동시에 부르면 LD 안쪽 통로가 막힌 적이 있음)
function Invoke-Ld([string]$cmd, [int]$timeoutMs = 20000) {
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $LdExe
    $psi.Arguments = '-s ' + $Index + ' "' + $cmd + '"'
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    $p = [Diagnostics.Process]::Start($psi)
    $outTask = $p.StandardOutput.ReadToEndAsync()
    $null = $p.StandardError.ReadToEndAsync()
    if (-not $p.WaitForExit($timeoutMs)) { try { $p.Kill() } catch {}; return $null }
    $null = $outTask.Wait(5000)
    return $outTask.Result
}

$script:FrameNo = 0
function Get-Screen {
    $o = Invoke-Ld 'screencap -p /data/local/tmp/sxsm.png && base64 /data/local/tmp/sxsm.png; rm -f /data/local/tmp/sxsm.png' 30000
    if (-not $o) { return $null }
    $s = $o -replace '[^A-Za-z0-9+/=]', ''
    $s = $s.TrimEnd('=')
    $s = $s + ('=' * ((4 - $s.Length % 4) % 4))
    try { $bytes = [Convert]::FromBase64String($s) } catch { return $null }
    if ($bytes.Length -lt 10000) { return $null }
    if ($SaveFrames) {
        $script:FrameNo++
        [IO.File]::WriteAllBytes((Join-Path $FrameDir ('f{0:D5}.png' -f $script:FrameNo)), $bytes)
    }
    $ms = New-Object IO.MemoryStream(, $bytes)
    try {
        $b0 = [Drawing.Image]::FromStream($ms)
        $b = New-Object Drawing.Bitmap $b0
        $b0.Dispose()
        return $b
    } catch { return $null } finally { $ms.Dispose() }
}

function Find-State($bmp) {
    foreach ($st in $States) {
        $ok = $true
        foreach ($n in $st.Need) {
            if ([SxsMatch]::Diff($bmp, $T[$n], $Pos[$n][0], $Pos[$n][1]) -gt $Thr) { $ok = $false; break }
        }
        if ($ok) { return $st }
    }
    return $null
}

# 로비 맵: 노란 테두리 칸들 중 맨 위 것 (맨 아래는 지금 있는 칸). 두 개 넘게 안 잡히면 null
function Get-LobbyBox($bmp) {
    $c = [SxsMatch]::Clusters($bmp, (New-Object Drawing.Rectangle 100, 560, 750, 640), 204, 207, 103, 28, 6, 8)
    if ($c.Count -lt 2) { return $null }
    $x = $c[0][0]; $y = $c[0][1]
    return @(($x - 28), ($y - 28), ($x + 28), ($y + 28))
}

# 버튼 안 아무 데나 (가운데 쪽으로 몰리게), 누르는 시간과 손 떨림도 매번 다르게
function Invoke-HumanTap($box) {
    $cx = ($box[0] + $box[2]) / 2.0; $cy = ($box[1] + $box[3]) / 2.0
    $w = $box[2] - $box[0]; $h = $box[3] - $box[1]
    $x = [int][Math]::Round([Math]::Min($box[2] - $w * 0.12, [Math]::Max($box[0] + $w * 0.12, (Get-Gauss $cx ($w / 6.0)))))
    $y = [int][Math]::Round([Math]::Min($box[3] - $h * 0.15, [Math]::Max($box[1] + $h * 0.15, (Get-Gauss $cy ($h / 6.0)))))
    $x2 = $x + $Rng.Next(-2, 3); $y2 = $y + $Rng.Next(-2, 3)
    $dur = [int](Get-LogNormal 95 0.35 45 250)
    $null = Invoke-Ld ('input swipe {0} {1} {2} {3} {4}' -f $x, $y, $x2, $y2, $dur)
    return ('{0},{1} · {2}ms' -f $x, $y, $dur)
}

# 버튼을 보고 누르기까지 걸리는 시간
function Wait-Reaction([string]$name) {
    if ($name -eq 'accept') {
        # 남을 기다리게 하는 버튼은 빠르게 (누르기 직전 한 번 더 보는 데 1초쯤 더 걸림)
        Start-Sleep -Milliseconds ([int](Get-LogNormal 300 0.5 100 900))
        return
    }
    $ms = Get-LogNormal 1100 0.45 400 4000
    if (($name -eq 'list' -or $name -eq 'ready' -or $name -eq 'result') -and $Rng.NextDouble() -lt 0.05) {
        $ms += Get-Uniform 3000 9000   # 가끔 딴 데 보다가 누름
    }
    Start-Sleep -Milliseconds ([int]$ms)
}

if (-not (Test-Path -LiteralPath $LdExe)) { Write-Host "ld.exe 를 못 찾았어요: $LdExe"; exit 1 }

# 한 번에 하나만: LD 안쪽 통로를 둘이 같이 쓰면 막힌다 (12-09 두 번 겪음)
$script:Mutex = New-Object Threading.Mutex($false, 'Global\sxs-macro-ld')
$got = $false
try { $got = $script:Mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $got = $true }
if (-not $got) {
    if ($Probe) { Write-Host 'probe: busy' } else { Log '다른 매크로가 이미 돌고 있어서 시작하지 않아요' }
    exit 3
}
if ($SaveFrames -and -not (Test-Path -LiteralPath $FrameDir)) { $null = New-Item -ItemType Directory -Path $FrameDir }

if ($Probe) {
    if ($ProbeFile) { $b0 = [Drawing.Image]::FromFile($ProbeFile); $bmp = New-Object Drawing.Bitmap $b0; $b0.Dispose() } else { $bmp = Get-Screen }
    if (-not $bmp) { Write-Host 'probe: capture failed'; exit 2 }
    Write-Host ('probe: size {0}x{1}' -f $bmp.Width, $bmp.Height)
    foreach ($n in $Pos.Keys) {
        Write-Host ('probe: {0,-12} {1,7:N1}' -f $n, [SxsMatch]::Diff($bmp, $T[$n], $Pos[$n][0], $Pos[$n][1]))
    }
    $st = Find-State $bmp
    if ($st) { Write-Host ('probe: state ' + $st.Name) } else { Write-Host 'probe: state none' }
    if ($st -and $st.Name -eq 'lobby') { $lb = Get-LobbyBox $bmp; Write-Host ('probe: lobby box ' + ($lb -join ',')) }
    $bmp.Dispose()
    exit 0
}

if (Test-Path -LiteralPath $StopFile) { Remove-Item -LiteralPath $StopFile }
$limits = @()
if ($MaxCycles -gt 0) { $limits += "최대 ${MaxCycles}바퀴" }
if ($MaxHours -gt 0) { $limits += "최대 ${MaxHours}시간" }
if ($NoBreaks) { $limits += '쉬는 시간 없음' }
if ($limits.Count -eq 0) { $limits += '제한 없음' }
Log ('시작해요 (' + ($limits -join ' · ') + ')')

$started = Get-Date
$cycles = 0
$nextBreak = $Rng.Next(5, 12)
Write-Status 'starting'
$lastKnown = Get-Date
$lastSaid = ''
$lastTap = ''
$repeat = 0
$fails = 0
$handled = @{}      # maybe 화면이 이번에 나왔을 때 어떻게 했는지
$script:ThumbsDone = $false
$prevName = ''

while ($true) {
    if (Test-Path -LiteralPath $StopFile) { Remove-Item -LiteralPath $StopFile; Log '멈춰 달라는 요청이 와서 멈춰요'; break }
    if ($MaxHours -gt 0 -and ((Get-Date) - $started).TotalHours -ge $MaxHours) { Log "정한 시간(${MaxHours}시간)이 지나서 멈춰요"; break }

    $bmp = Get-Screen
    if (-not $bmp) {
        $fails++
        if ($fails -ge 10) { Log '화면을 10번 연속 못 찍어서 멈춰요 (LD플레이어를 껐다 켜 주세요)'; break }
        Start-Sleep -Seconds 3
        continue
    }
    $fails = 0
    if ($bmp.Width -ne 900 -or $bmp.Height -ne 1600) {
        Log ('화면 크기가 {0}x{1} 이에요. 900x1600 세로에서만 돌아서 멈춰요' -f $bmp.Width, $bmp.Height)
        $bmp.Dispose(); break
    }
    $st = Find-State $bmp
    $bmp.Dispose()
    $curName = ''
    if ($st) { $curName = $st.Name }
    $isNew = ($curName -ne $prevName)   # 바로 앞에 본 화면과 다르면 새로 나온 것
    $prevName = $curName
    if ($curName) { Write-Status $curName } else { Write-Status 'unknown' }
    if ($curName -and $curName -ne 'result') { $script:ThumbsDone = $false }

    if (-not $st) {
        if (((Get-Date) - $lastKnown).TotalMinutes -ge $IdleLimitMin) { Log "아는 화면이 ${IdleLimitMin}분 동안 안 나와서 멈춰요"; break }
        Start-Sleep -Milliseconds ([int](Get-Uniform 250 800))
        continue
    }
    $lastKnown = Get-Date
    if ($st.Name -ne $lastSaid -or ($isNew -and $st.Kind -eq 'maybe')) { Log $st.Say; $lastSaid = $st.Name }

    if ($st.Kind -eq 'wait') { $lastTap = ''; $repeat = 0; Start-Sleep -Milliseconds ([int](Get-Uniform 300 900)); continue }

    # 준비 · 로비: 한 번 나올 때마다 15% 는 안 누르고 자동으로 넘어가게 둔다
    #   준비: 누르기 직전에 다시 봐서 아직 노란 「준비」일 때만 (자동 준비 뒤엔 같은 자리가 「준비 취소」)
    #   로비: 한 번 나올 때 한 번만 투표
    if ($st.Kind -eq 'maybe') {
        $now = Get-Date
        $occ = $handled[$st.Name]
        if ($isNew -or -not $occ) {
            $occ = @{ Skip = $false; LastTap = $null; Taps = 0 }   # 남을 기다리게 하니 건너뛰지 않음
            $handled[$st.Name] = $occ
            if ($occ.Skip) { Log '  (이번엔 안 누르고 자동으로 넘어가게 둬요)' }
        }
        $canTap = -not $occ.Skip
        if ($canTap -and $occ.LastTap) {
            $canTap = ($st.Name -eq 'prep' -and ($now - $occ.LastTap).TotalSeconds -ge 3 -and $occ.Taps -lt 3)
        }
        if (-not $canTap) { Start-Sleep -Milliseconds ([int](Get-Uniform 800 2000)); continue }

        Start-Sleep -Milliseconds ([int](Get-LogNormal 300 0.5 100 900))   # 준비·로비는 남을 기다리게 하니 빠르게
        $bmp2 = Get-Screen
        if (-not $bmp2) { continue }
        $st2 = Find-State $bmp2
        $box = $st.Box
        if ($st2 -and $st2.Name -eq 'lobby') { $box = Get-LobbyBox $bmp2 }
        $bmp2.Dispose()
        if (-not $st2 -or $st2.Name -ne $st.Name) { continue }
        if (-not $box) { Log '  (노란 칸을 못 찾아서 그냥 둬요)'; $occ.LastTap = Get-Date; $occ.Taps = 99; continue }

        $how = Invoke-HumanTap $box
        $occ.LastTap = Get-Date
        $occ.Taps++
        if ($st.Name -eq 'prep') {
            Start-Sleep -Milliseconds ([int](Get-Uniform 700 1200))
            $bmp3 = Get-Screen
            $st3 = $null
            if ($bmp3) { $st3 = Find-State $bmp3; $bmp3.Dispose() }
            if ($st3 -and $st3.Name -eq 'prep') { Log "  준비를 눌렀는데 아직 그대로예요 ($how) · 다시 볼게요" }
            else { Log "  준비 눌렀어요 ($how)" }
            continue
        }
        Log "  투표했어요 ($how)"
        Start-Sleep -Milliseconds ([int]($st.After + (Get-Uniform 0 800)))
        continue
    }

    # 쉬는 시간: 바퀴를 채웠고, 목록이나 던전 화면(매칭 전)에 있을 때만
    if (-not $NoBreaks -and $cycles -ge $nextBreak -and ($st.Name -eq 'list' -or $st.Name -eq 'ready')) {
        $min = Get-Uniform 2 8
        Log ('{0} 바퀴 돌아서 {1:N1}분 쉬어요' -f $cycles, $min)
        $until = (Get-Date).AddMinutes($min)
        $script:BreakUntil = $until.ToString('o')
        while ((Get-Date) -lt $until) {
            if (Test-Path -LiteralPath $StopFile) { break }
            Write-Status 'break'
            Start-Sleep -Seconds 5
        }
        $script:BreakUntil = ''
        $nextBreak = $cycles + $Rng.Next(5, 12)
        $lastKnown = Get-Date
        continue
    }

    # 결과 화면: 나가기 전에 같이 한 사람들 따봉 (순서 섞어서, 사이사이 띄엄띄엄)
    if ($st.Name -eq 'result' -and -not $NoThumbs -and -not $script:ThumbsDone) {
        $script:ThumbsDone = $true
        Start-Sleep -Milliseconds ([int](Get-LogNormal 1200 0.4 500 3000))
        $bmpT = Get-Screen
        $boxes = @()
        if ($bmpT) {
            $stT = Find-State $bmpT
            if ($stT -and $stT.Name -eq 'result') { $boxes = Get-ThumbBoxes $bmpT }
            $bmpT.Dispose()
        }
        if ($boxes.Count -gt 0) {
            $idx = @(0..($boxes.Count - 1) | Sort-Object { $Rng.Next() })
            foreach ($i in $idx) {
                $null = Invoke-HumanTap $boxes[$i]
                Start-Sleep -Milliseconds ([int](Get-Uniform 350 1100))
            }
            Log ('  따봉 {0}명 줬어요' -f $boxes.Count)
        } else {
            Log '  따봉 줄 사람이 없어요'
        }
    }

    # 꼭 누르는 화면: 반응 시간만큼 기다렸다가, 아직 같은 화면인지 한 번 더 보고 누른다
    Wait-Reaction $st.Name
    $bmp2 = Get-Screen
    if (-not $bmp2) { continue }
    $st2 = Find-State $bmp2
    $bmp2.Dispose()
    if (-not $st2 -or $st2.Name -ne $st.Name) { continue }

    if ($st.Name -eq $lastTap) { $repeat++ } else { $repeat = 1 }
    if ($repeat -gt 6) { Log ("같은 화면({0})에서 6번 눌러도 안 넘어가서 멈춰요" -f $st.Name); break }

    $null = Invoke-HumanTap $st.Box
    $lastTap = $st.Name
    if ($st.Name -eq 'result' -and $repeat -eq 1) {
        $cycles++
        Log "한 바퀴 끝 · ${cycles}번째"
        if ($MaxCycles -gt 0 -and $cycles -ge $MaxCycles) { Log '정한 횟수를 채워서 멈춰요'; break }
    }
    Start-Sleep -Milliseconds ([int]($st.After + (Get-Uniform 0 1200)))
}
Write-Status 'stopped'
foreach ($b in $T.Values) { $b.Dispose() }
$ThumbTpl.Dispose()
