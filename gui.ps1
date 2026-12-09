# 해신궁 도움 매크로 · 창
# macro.ps1 을 숨은 창으로 띄우고, macro.log 와 status.json 을 읽어서 보여 준다.
param(
    [string]$RenderTo = '',   # 창을 띄우지 않고 그림으로만 그려 보기 (확인용)
    [string]$Demo = ''        # RenderTo 와 같이: running / idle / break
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$Macro = Join-Path $Here 'macro.ps1'
$LogFile = Join-Path $Here 'macro.log'
$StatusFile = Join-Path $Here 'status.json'
$StopFile = Join-Path $Here 'STOP'
$LdConsole = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$PsExe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="해신궁 도움 매크로" Width="468" Height="960"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent"
        ResizeMode="CanMinimize" WindowStartupLocation="CenterScreen"
        FontFamily="Pretendard, Malgun Gothic, Segoe UI" FontSize="13"
        TextOptions.TextFormattingMode="Display" UseLayoutRounding="True" SnapsToDevicePixels="True">
  <Window.Resources>
    <SolidColorBrush x:Key="Bg" Color="#121317"/>
    <SolidColorBrush x:Key="CardBg" Color="#1A1C21"/>
    <SolidColorBrush x:Key="Line" Color="#272A32"/>
    <SolidColorBrush x:Key="Ink" Color="#ECEDEF"/>
    <SolidColorBrush x:Key="Muted" Color="#8A8F99"/>
    <SolidColorBrush x:Key="Faint" Color="#5C616B"/>
    <SolidColorBrush x:Key="Accent" Color="#D9DD72"/>
    <SolidColorBrush x:Key="AccentInk" Color="#1C1E0E"/>

    <Style x:Key="Card" TargetType="Border">
      <Setter Property="Background" Value="{StaticResource CardBg}"/>
      <Setter Property="BorderBrush" Value="{StaticResource Line}"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="16"/>
    </Style>
    <Style x:Key="Label" TargetType="TextBlock">
      <Setter Property="Foreground" Value="{StaticResource Muted}"/>
      <Setter Property="FontSize" Value="12"/>
    </Style>
    <Style x:Key="StatValue" TargetType="TextBlock">
      <Setter Property="Foreground" Value="{StaticResource Ink}"/>
      <Setter Property="FontFamily" Value="Segoe UI Variable Display, Segoe UI"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="FontSize" Value="24"/>
      <Setter Property="Margin" Value="0,4,0,0"/>
    </Style>

    <Style x:Key="Primary" TargetType="Button">
      <Setter Property="Foreground" Value="{StaticResource AccentInk}"/>
      <Setter Property="Background" Value="{StaticResource Accent}"/>
      <Setter Property="FontSize" Value="15"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="14" BorderThickness="1" BorderBrush="{TemplateBinding BorderBrush}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.92"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.8"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Secondary" TargetType="Button" BasedOn="{StaticResource Primary}">
      <Setter Property="Foreground" Value="{StaticResource Ink}"/>
      <Setter Property="Background" Value="#23262D"/>
      <Setter Property="BorderBrush" Value="{StaticResource Line}"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="FontWeight" Value="Normal"/>
    </Style>
    <Style x:Key="ChromeBtn" TargetType="Button">
      <Setter Property="Foreground" Value="{StaticResource Muted}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="Transparent" CornerRadius="8" Width="30" Height="30">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#23262D"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Seg" TargetType="RadioButton">
      <Setter Property="Foreground" Value="{StaticResource Muted}"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="b" Background="Transparent" CornerRadius="10" Height="34" Margin="2">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="b" Property="Background" Value="#2D3038"/>
                <Setter Property="Foreground" Value="{StaticResource Ink}"/>
                <Setter Property="FontWeight" Value="SemiBold"/>
              </Trigger>
              <Trigger Property="IsMouseOver" Value="True"><Setter Property="Foreground" Value="{StaticResource Ink}"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.5"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="SegBox" TargetType="Border">
      <Setter Property="Background" Value="#14161A"/>
      <Setter Property="BorderBrush" Value="{StaticResource Line}"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="12"/>
      <Setter Property="Padding" Value="2"/>
      <Setter Property="Margin" Value="0,8,0,0"/>
    </Style>

    <Style x:Key="Input" TargetType="TextBox">
      <Setter Property="Foreground" Value="{StaticResource Ink}"/>
      <Setter Property="CaretBrush" Value="{StaticResource Ink}"/>
      <Setter Property="FontSize" Value="14"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border x:Name="b" Background="#14161A" BorderBrush="#272A32" BorderThickness="1" CornerRadius="10" Padding="12,0">
              <ScrollViewer x:Name="PART_ContentHost" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#D9DD72"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.5"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Switch" TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Border x:Name="track" Width="46" Height="26" CornerRadius="13" Background="#2D3038">
              <Ellipse x:Name="knob" Width="20" Height="20" Fill="#C9CCD2" HorizontalAlignment="Left" Margin="3,0,0,0"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="track" Property="Background" Value="{StaticResource Accent}"/>
                <Setter TargetName="knob" Property="HorizontalAlignment" Value="Right"/>
                <Setter TargetName="knob" Property="Margin" Value="0,0,3,0"/>
                <Setter TargetName="knob" Property="Fill" Value="{StaticResource AccentInk}"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="track" Property="Opacity" Value="0.5"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Border Margin="14" CornerRadius="20" Background="{StaticResource Bg}" BorderBrush="{StaticResource Line}" BorderThickness="1">
    <Border.Effect><DropShadowEffect BlurRadius="22" ShadowDepth="0" Opacity="0.5" Color="Black"/></Border.Effect>
    <Grid Margin="20,12,20,18">
      <Grid.RowDefinitions>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="*"/>
        <RowDefinition Height="Auto"/>
      </Grid.RowDefinitions>

      <!-- 제목 줄 (끌어서 옮기기) -->
      <Grid x:Name="TitleBar" Background="Transparent" Margin="0,4,0,0">
        <StackPanel VerticalAlignment="Center">
          <TextBlock Text="해신궁 도움 매크로" Foreground="{StaticResource Ink}" FontSize="17" FontWeight="SemiBold"/>
          <TextBlock Text="소드 x 스태프 · 일일 던전 · 해신궁 유적 어려움" Style="{StaticResource Label}" Margin="0,3,0,0"/>
        </StackPanel>
        <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top">
          <Button x:Name="MinBtn" Style="{StaticResource ChromeBtn}" ToolTip="최소화">
            <Path Data="M0,0 L10,0" Stroke="#8A8F99" StrokeThickness="1.4" Width="10" Height="2"/>
          </Button>
          <Button x:Name="CloseBtn" Style="{StaticResource ChromeBtn}" ToolTip="닫기" Margin="2,0,0,0">
            <Path Data="M0,0 L10,10 M10,0 L0,10" Stroke="#8A8F99" StrokeThickness="1.4" Width="10" Height="10"/>
          </Button>
        </StackPanel>
      </Grid>

      <!-- 지금 상태 -->
      <Border Grid.Row="1" Style="{StaticResource Card}" Margin="0,16,0,0" Padding="20,18">
        <StackPanel>
          <Grid>
            <Border x:Name="Pill" CornerRadius="11" Padding="11,5" HorizontalAlignment="Left" Background="#262931">
              <StackPanel Orientation="Horizontal">
                <Ellipse x:Name="PillDot" Width="8" Height="8" Fill="#8A8F99" VerticalAlignment="Center" Margin="0,0,8,0"/>
                <TextBlock x:Name="PillText" Text="멈춰 있어요" Foreground="{StaticResource Ink}" FontSize="12" FontWeight="SemiBold"/>
              </StackPanel>
            </Border>
            <TextBlock x:Name="LdText" Text="LD플레이어 확인 중" Style="{StaticResource Label}" HorizontalAlignment="Right" VerticalAlignment="Center"/>
          </Grid>
          <TextBlock x:Name="ScreenText" Text="준비됐어요" Foreground="{StaticResource Ink}"
                     FontSize="20" FontWeight="SemiBold" Margin="0,16,0,0" TextWrapping="Wrap" LineHeight="28"/>
          <TextBlock x:Name="ScreenSub" Text="게임을 일일 던전 목록이나 해신궁 유적 · 어려움 화면에 두고 시작하기를 눌러 주세요" Style="{StaticResource Label}" Margin="0,6,0,0" TextWrapping="Wrap"/>
          <Border Height="1" Background="{StaticResource Line}" Margin="0,18,0,14"/>
          <UniformGrid Columns="3">
            <StackPanel>
              <TextBlock Text="끝낸 바퀴" Style="{StaticResource Label}"/>
              <TextBlock x:Name="CyclesText" Text="0" Style="{StaticResource StatValue}"/>
            </StackPanel>
            <StackPanel>
              <TextBlock Text="지난 시간" Style="{StaticResource Label}"/>
              <TextBlock x:Name="ElapsedText" Text="0:00:00" Style="{StaticResource StatValue}"/>
            </StackPanel>
            <StackPanel>
              <TextBlock x:Name="BreakLabel" Text="다음 쉬는 시간" Style="{StaticResource Label}"/>
              <TextBlock x:Name="BreakText" Text="-" Style="{StaticResource StatValue}"/>
            </StackPanel>
          </UniformGrid>
        </StackPanel>
      </Border>

      <!-- 설정 -->
      <Border Grid.Row="2" Style="{StaticResource Card}" Margin="0,12,0,0" Padding="20,16,20,18">
        <StackPanel x:Name="SettingsPanel">
          <TextBlock Text="시간 제한" Style="{StaticResource Label}"/>
          <Border Style="{StaticResource SegBox}">
            <UniformGrid Columns="4">
              <RadioButton x:Name="H0" GroupName="h" Content="없음" Tag="0" Style="{StaticResource Seg}"/>
              <RadioButton x:Name="H1" GroupName="h" Content="1시간" Tag="1" Style="{StaticResource Seg}"/>
              <RadioButton x:Name="H2" GroupName="h" Content="2시간" Tag="2" Style="{StaticResource Seg}" IsChecked="True"/>
              <RadioButton x:Name="H4" GroupName="h" Content="4시간" Tag="4" Style="{StaticResource Seg}"/>
            </UniformGrid>
          </Border>
          <TextBlock Text="바퀴 제한" Style="{StaticResource Label}" Margin="0,14,0,0"/>
          <Border Style="{StaticResource SegBox}">
            <UniformGrid Columns="5">
              <RadioButton x:Name="C0" GroupName="c" Content="없음" Tag="0" Style="{StaticResource Seg}" IsChecked="True"/>
              <RadioButton x:Name="C100" GroupName="c" Content="100" Tag="100" Style="{StaticResource Seg}"/>
              <RadioButton x:Name="C200" GroupName="c" Content="200" Tag="200" Style="{StaticResource Seg}"/>
              <RadioButton x:Name="C300" GroupName="c" Content="300" Tag="300" Style="{StaticResource Seg}"/>
              <RadioButton x:Name="CX" GroupName="c" Content="직접" Tag="-1" Style="{StaticResource Seg}"/>
            </UniformGrid>
          </Border>
          <Grid x:Name="CustomRow" Margin="0,8,0,0" Visibility="Collapsed">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <TextBox x:Name="CustomCycles" Style="{StaticResource Input}" Height="38" MaxLength="4" Text="50"/>
            <TextBlock Grid.Column="1" Text="바퀴 돌고 멈춰요" Style="{StaticResource Label}" VerticalAlignment="Center" Margin="10,0,4,0"/>
          </Grid>
          <Grid Margin="0,16,0,0">
            <StackPanel VerticalAlignment="Center">
              <TextBlock Text="중간중간 쉬기" Foreground="{StaticResource Ink}" FontSize="14"/>
              <TextBlock Text="5~11바퀴마다 2~8분 쉬어요" Style="{StaticResource Label}" Margin="0,3,0,0"/>
            </StackPanel>
            <CheckBox x:Name="BreakToggle" Style="{StaticResource Switch}" IsChecked="True" HorizontalAlignment="Right" VerticalAlignment="Center"/>
          </Grid>
          <Grid Margin="0,14,0,0">
            <StackPanel VerticalAlignment="Center">
              <TextBlock Text="마지막에 따봉 주기" Foreground="{StaticResource Ink}" FontSize="14"/>
              <TextBlock Text="결과 화면에서 같이 한 사람들에게 따봉을 눌러요" Style="{StaticResource Label}" Margin="0,3,0,0"/>
            </StackPanel>
            <CheckBox x:Name="ThumbToggle" Style="{StaticResource Switch}" IsChecked="True" HorizontalAlignment="Right" VerticalAlignment="Center"/>
          </Grid>
        </StackPanel>
      </Border>

      <!-- 버튼 -->
      <Grid Grid.Row="3" Margin="0,14,0,0">
        <Grid.ColumnDefinitions>
          <ColumnDefinition Width="*"/>
          <ColumnDefinition Width="Auto"/>
        </Grid.ColumnDefinitions>
        <Button x:Name="StartBtn" Style="{StaticResource Primary}" Content="시작하기" Height="50"/>
        <Button x:Name="ProbeBtn" Grid.Column="1" Style="{StaticResource Secondary}" Content="지금 화면 확인" Height="50" Width="132" Margin="10,0,0,0"/>
      </Grid>

      <!-- 기록 -->
      <Border Grid.Row="4" Style="{StaticResource Card}" Margin="0,14,0,0" Padding="18,14,10,12">
        <Grid>
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <Grid Margin="0,0,8,8">
            <TextBlock Text="기록" Foreground="{StaticResource Ink}" FontSize="14" FontWeight="SemiBold"/>
            <TextBlock x:Name="LogCount" Text="" Style="{StaticResource Label}" HorizontalAlignment="Right" VerticalAlignment="Center"/>
          </Grid>
          <ScrollViewer x:Name="LogScroll" Grid.Row="1" VerticalScrollBarVisibility="Hidden" HorizontalScrollBarVisibility="Disabled">
            <StackPanel x:Name="LogPanel"/>
          </ScrollViewer>
        </Grid>
      </Border>

      <TextBlock Grid.Row="5" x:Name="Footer" Text="창을 닫으면 매크로도 같이 멈춰요" Foreground="{StaticResource Faint}" FontSize="11" Margin="4,12,0,0"/>
    </Grid>
  </Border>
</Window>
'@

$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
foreach ($n in 'TitleBar', 'MinBtn', 'CloseBtn', 'Pill', 'PillDot', 'PillText', 'LdText', 'ScreenText', 'ScreenSub',
               'CyclesText', 'ElapsedText', 'BreakLabel', 'BreakText', 'SettingsPanel', 'H0', 'H1', 'H2', 'H4',
               'C0', 'C100', 'C200', 'C300', 'CX', 'CustomRow', 'CustomCycles', 'BreakToggle', 'ThumbToggle', 'StartBtn', 'ProbeBtn', 'LogScroll', 'LogPanel', 'LogCount') {
    $ui[$n] = $win.FindName($n)
}
$bc = New-Object Windows.Media.BrushConverter
function Brush([string]$hex) { return $bc.ConvertFromString($hex) }

$StateText = @{
    starting = @('시작하는 중이에요', '화면을 처음 확인하고 있어요')
    list     = @('던전 목록', '해신궁 유적을 고르는 중이에요')
    ready    = @('던전 화면', '매칭을 누르는 중이에요')
    matching = @('매칭 기다리는 중', '같이 갈 사람을 찾고 있어요')
    accept   = @('매칭 성공', '수락을 누르는 중이에요')
    prep     = @('전투 준비', '준비를 누르는 중이에요')
    lobby    = @('로비 맵', '다음 맵에 투표하는 중이에요')
    result   = @('결과 화면', '나가기를 누르는 중이에요')
    unknown  = @('전투 중', '전투나 로딩 화면이라 기다리고 있어요')
    break    = @('쉬는 중', '사람처럼 잠깐 쉬고 있어요')
}

# ---------- 화면 상태 ----------
function Set-Pill([string]$mode, [string]$text) {
    switch ($mode) {
        'run'   { $ui.Pill.Background = Brush '#2A2C1C'; $ui.PillDot.Fill = Brush '#D9DD72' }
        'break' { $ui.Pill.Background = Brush '#1E2433'; $ui.PillDot.Fill = Brush '#7AA2F7' }
        'stop'  { $ui.Pill.Background = Brush '#262931'; $ui.PillDot.Fill = Brush '#8A8F99' }
        'warn'  { $ui.Pill.Background = Brush '#33201F'; $ui.PillDot.Fill = Brush '#F2555A' }
    }
    $ui.PillText.Text = $text
}

function Add-LogLine([string]$line) {
    $line = $line.Trim([char]0xFEFF).TrimEnd()
    if (-not $line) { return }
    $time = ''; $msg = $line
    if ($line -match '^\d\d-\d\d (\d\d:\d\d:\d\d)\s+(.*)$') { $time = $Matches[1]; $msg = $Matches[2] }
    $tb = New-Object Windows.Controls.TextBlock
    $tb.TextWrapping = 'Wrap'
    $tb.Margin = '0,0,0,6'
    $tb.FontSize = 12.5
    $r1 = New-Object Windows.Documents.Run ($time + '   ')
    $r1.Foreground = Brush '#5C616B'
    $r1.FontFamily = 'Consolas, Segoe UI'
    $r2 = New-Object Windows.Documents.Run $msg.Trim()
    $r2.Foreground = if ($msg.StartsWith('  ')) { Brush '#8A8F99' } else { Brush '#D5D7DB' }
    $null = $tb.Inlines.Add($r1); $null = $tb.Inlines.Add($r2)
    $null = $ui.LogPanel.Children.Add($tb)
    while ($ui.LogPanel.Children.Count -gt 300) { $ui.LogPanel.Children.RemoveAt(0) }
    $ui.LogCount.Text = ('{0}줄' -f $ui.LogPanel.Children.Count)
    $ui.LogScroll.ScrollToEnd()
}

function Set-Running([bool]$on) {
    $ui.SettingsPanel.IsEnabled = -not $on
    $ui.ProbeBtn.IsEnabled = -not $on
    if ($on) {
        $ui.StartBtn.Content = '멈추기'
        $ui.StartBtn.Background = Brush '#2A1D1E'
        $ui.StartBtn.Foreground = Brush '#F2777B'
        $ui.StartBtn.BorderBrush = Brush '#4A2A2C'
    } else {
        $ui.StartBtn.Content = '시작하기'
        $ui.StartBtn.Background = Brush '#D9DD72'
        $ui.StartBtn.Foreground = Brush '#1C1E0E'
        $ui.StartBtn.BorderBrush = $null
    }
}

function Format-Span([TimeSpan]$t) {
    if ($t.TotalSeconds -lt 0) { $t = [TimeSpan]::Zero }
    return ('{0}:{1:D2}:{2:D2}' -f [int][Math]::Floor($t.TotalHours), $t.Minutes, $t.Seconds)
}

function Show-Status($s) {
    $ui.CyclesText.Text = [string]$s.cycles
    try { $ui.ElapsedText.Text = Format-Span ((Get-Date) - [DateTime]::Parse($s.started)) } catch {}
    $st = [string]$s.state
    $t = $StateText[$st]
    if ($t) { $ui.ScreenText.Text = $t[0]; $ui.ScreenSub.Text = $t[1] }
    if ($st -eq 'break' -and $s.breakUntil) {
        Set-Pill 'break' '쉬는 중이에요'
        $ui.BreakLabel.Text = '쉬는 시간 남음'
        try { $ui.BreakText.Text = (Format-Span ([DateTime]::Parse($s.breakUntil) - (Get-Date))).Substring(2) } catch {}
    } else {
        if (-not $script:StopAsked) { Set-Pill 'run' '도는 중이에요' }
        $ui.BreakLabel.Text = '다음 쉬는 시간'
        if (-not $s.breaks) { $ui.BreakText.Text = '안 쉬어요' }
        else {
            $left = [int]$s.nextBreak - [int]$s.cycles
            if ($left -le 0) { $ui.BreakText.Text = '곧' } else { $ui.BreakText.Text = ('{0}바퀴 뒤' -f $left) }
        }
    }
}

# ---------- 확인용: 그림으로만 그리기 ----------
if ($RenderTo) {
    $ui.LdText.Text = 'LD플레이어 켜져 있어요'
    if ($Demo -eq 'custom') { $ui.CX.IsChecked = $true; $ui.CustomRow.Visibility = 'Visible'; $ui.CustomCycles.Text = '150' }
    if ($Demo -eq 'running' -or $Demo -eq 'break') {
        Set-Running $true
        $now = Get-Date
        $demoStatus = [pscustomobject]@{ state = 'prep'; cycles = 7; nextBreak = 10; breaks = $true; breakUntil = ''; started = $now.AddMinutes(-21).AddSeconds(-34).ToString('o') }
        if ($Demo -eq 'break') { $demoStatus.state = 'break'; $demoStatus.breakUntil = $now.AddMinutes(4).AddSeconds(12).ToString('o') }
        Show-Status $demoStatus
        foreach ($l in @('12-09 16:46:12  시작해요 (최대 2 시간) · 멈추려면 Ctrl+C 또는 stop.bat', '12-09 16:46:13  목록 → 해신궁 유적',
                         '12-09 16:46:18  던전 화면 → 매칭', '12-09 16:46:24  매칭 기다리는 중', '12-09 16:46:32  매칭 성공 → 수락',
                         '12-09 16:46:40  전투 준비 → 준비', '12-09 16:46:44    준비 눌렀어요 (565,1184 · 84ms)', '12-09 16:46:44  로비 맵 → 투표',
                         '12-09 16:46:46    투표했어요 (511,833 · 74ms)', '12-09 16:49:05  결과 화면 → 나가기', '12-09 16:49:08  한 바퀴 끝 · 7 번째')) { Add-LogLine $l }
    } else {
        Add-LogLine '12-09 16:30:02  창을 열었어요'
    }
    $root = $win.Content
    $w = [double]$win.Width; $h = [double]$win.Height
    $root.Measure((New-Object Windows.Size $w, $h))
    $root.Arrange((New-Object Windows.Rect 0, 0, $w, $h))
    $root.UpdateLayout()
    $ui.LogScroll.ScrollToEnd(); $root.UpdateLayout()
    $scale = 1.5
    $bmp = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]($w * $scale)), ([int]($h * $scale)), (96 * $scale), (96 * $scale), ([Windows.Media.PixelFormats]::Pbgra32)
    $bmp.Render($root)
    $enc = New-Object Windows.Media.Imaging.PngBitmapEncoder
    $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
    $fs = [IO.File]::Create($RenderTo); $enc.Save($fs); $fs.Close()
    'rendered'
    exit 0
}

# ---------- 실제 동작 ----------
$script:Proc = $null
$script:ProbeProc = $null
$script:ProbeOut = Join-Path $env:TEMP 'sxs-macro-probe.txt'
$script:StopAsked = $null
$script:LogPos = 0
$script:Tick = 0
$script:LdOn = $false
if (Test-Path -LiteralPath $LogFile) { $script:LogPos = (Get-Item -LiteralPath $LogFile).Length }

function Read-NewLog {
    if (-not (Test-Path -LiteralPath $LogFile)) { return }
    try {
        $fs = [IO.File]::Open($LogFile, 'Open', 'Read', 'ReadWrite')
        try {
            if ($fs.Length -lt $script:LogPos) { $script:LogPos = 0 }
            if ($fs.Length -eq $script:LogPos) { return }
            $null = $fs.Seek($script:LogPos, 'Begin')
            $buf = New-Object byte[] ($fs.Length - $script:LogPos)
            $n = $fs.Read($buf, 0, $buf.Length)
            $text = [Text.Encoding]::UTF8.GetString($buf, 0, $n)
            $last = $text.LastIndexOf("`n")
            if ($last -lt 0) { return }   # 줄이 아직 덜 써짐
            $script:LogPos += [Text.Encoding]::UTF8.GetByteCount($text.Substring(0, $last + 1))
            foreach ($l in $text.Substring(0, $last + 1) -split "`r?`n") { Add-LogLine $l }
        } finally { $fs.Close() }
    } catch {}
}

function Read-Status {
    try { return (Get-Content -LiteralPath $StatusFile -Raw -Encoding UTF8 | ConvertFrom-Json) } catch { return $null }
}

function Test-Ld {
    if (-not (Test-Path -LiteralPath $LdConsole)) { $script:LdOn = $false; $ui.LdText.Text = 'LD플레이어를 못 찾았어요'; return }
    try {
        $o = & $LdConsole list2 2>$null | Select-Object -First 1
        $f = ([string]$o).Split(',')
        $script:LdOn = ($f.Count -ge 5 -and $f[4] -eq '1')
    } catch { $script:LdOn = $false }
    if ($script:LdOn) { $ui.LdText.Text = 'LD플레이어 켜져 있어요' } else { $ui.LdText.Text = 'LD플레이어가 꺼져 있어요' }
}

function Get-Checked([string[]]$names) {
    foreach ($n in $names) { if ($ui[$n].IsChecked) { return [int]$ui[$n].Tag } }
    return 0
}

function Start-Macro {
    Test-Ld
    if (-not $script:LdOn) {
        Set-Pill 'warn' 'LD플레이어가 꺼져 있어요'
        $ui.ScreenText.Text = 'LD플레이어를 먼저 켜 주세요'
        $ui.ScreenSub.Text = '게임을 일일 던전 화면에 두고 다시 시작해 주세요'
        return
    }
    if (Test-Path -LiteralPath $StopFile) { Remove-Item -LiteralPath $StopFile -Force }
    if (Test-Path -LiteralPath $StatusFile) { Remove-Item -LiteralPath $StatusFile -Force }
    $hours = Get-Checked @('H0', 'H1', 'H2', 'H4')
    $cyc = Get-Checked @('C0', 'C100', 'C200', 'C300', 'CX')
    if ($cyc -lt 0) {
        $n = 0
        if (-not [int]::TryParse($ui.CustomCycles.Text.Trim(), [ref]$n) -or $n -lt 1) {
            Set-Pill 'warn' '바퀴 수를 확인해 주세요'
            $ui.ScreenText.Text = '바퀴 수가 비어 있어요'
            $ui.ScreenSub.Text = '직접 입력 칸에 1 이상 숫자를 넣어 주세요'
            return
        }
        $cyc = $n
    }
    $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', ('"' + $Macro + '"'))
    if ($hours -gt 0) { $a += @('-MaxHours', $hours) }
    if ($cyc -gt 0) { $a += @('-MaxCycles', $cyc) }
    if (-not $ui.BreakToggle.IsChecked) { $a += '-NoBreaks' }
    if (-not $ui.ThumbToggle.IsChecked) { $a += '-NoThumbs' }
    $script:Proc = Start-Process -FilePath $PsExe -ArgumentList $a -WindowStyle Hidden -PassThru
    $script:StopAsked = $null
    Set-Running $true
    Set-Pill 'run' '도는 중이에요'
    $ui.ScreenText.Text = '시작하는 중이에요'
    $ui.ScreenSub.Text = '화면을 처음 확인하고 있어요'
    $ui.CyclesText.Text = '0'; $ui.ElapsedText.Text = '0:00:00'
}

function Stop-Macro {
    if (-not $script:Proc -or $script:Proc.HasExited) { return }
    New-Item -ItemType File -Path $StopFile -Force | Out-Null
    $script:StopAsked = Get-Date
    Set-Pill 'warn' '멈추는 중이에요'
    $ui.ScreenSub.Text = '지금 하던 동작만 끝내고 멈춰요'
    $ui.StartBtn.IsEnabled = $false
}

function On-Exited {
    $script:Proc = $null
    $script:StopAsked = $null
    Set-Running $false
    $ui.StartBtn.IsEnabled = $true
    Set-Pill 'stop' '멈춰 있어요'
    $ui.ScreenText.Text = '멈췄어요'
    $last = $ui.LogPanel.Children | Select-Object -Last 1
    if ($last) { $ui.ScreenSub.Text = ($last.Inlines | Select-Object -Last 1).Text } else { $ui.ScreenSub.Text = '' }
    if (Test-Path -LiteralPath $StopFile) { Remove-Item -LiteralPath $StopFile -Force -ErrorAction SilentlyContinue }
}

function Start-Probe {
    Test-Ld
    if (-not $script:LdOn) { Set-Pill 'warn' 'LD플레이어가 꺼져 있어요'; return }
    $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', ('"' + $Macro + '"'), '-Probe')
    $script:ProbeProc = Start-Process -FilePath $PsExe -ArgumentList $a -NoNewWindow -PassThru -RedirectStandardOutput $script:ProbeOut
    $ui.ProbeBtn.IsEnabled = $false
    $ui.StartBtn.IsEnabled = $false
    $ui.ScreenText.Text = '화면 확인하는 중이에요'
    $ui.ScreenSub.Text = '잠깐만요'
}

function On-ProbeDone {
    $script:ProbeProc = $null
    $ui.ProbeBtn.IsEnabled = $true
    $ui.StartBtn.IsEnabled = $true
    $out = ''
    try { $out = Get-Content -LiteralPath $script:ProbeOut -Raw -Encoding UTF8 } catch {}
    Remove-Item -LiteralPath $script:ProbeOut -Force -ErrorAction SilentlyContinue
    if ($out -match 'probe: busy') {
        $ui.ScreenText.Text = '다른 매크로가 돌고 있어요'
        $ui.ScreenSub.Text = '그게 멈춘 뒤에 다시 확인해 주세요'
    } elseif ($out -match 'probe: state (\w+)') {
        $st = $Matches[1]
        if ($st -eq 'none') {
            $ui.ScreenText.Text = '지금은 모르는 화면이에요'
            $ui.ScreenSub.Text = '일일 던전 목록이나 해신궁 유적 · 어려움 화면으로 가 주세요'
        } else {
            $t = $StateText[$st]
            $ui.ScreenText.Text = '지금 화면: ' + $t[0]
            $ui.ScreenSub.Text = '이 화면에서 시작하면 돼요'
        }
    } elseif ($out -match 'capture failed') {
        $ui.ScreenText.Text = '화면을 못 찍었어요'
        $ui.ScreenSub.Text = 'LD플레이어를 껐다 켜 보세요'
    } else {
        $ui.ScreenText.Text = '화면 확인이 안 됐어요'
        $ui.ScreenSub.Text = ''
    }
}

# 이벤트
$ui.TitleBar.Add_MouseLeftButtonDown({ $win.DragMove() })
$ui.MinBtn.Add_Click({ $win.WindowState = 'Minimized' })
$ui.CloseBtn.Add_Click({ $win.Close() })
$ui.StartBtn.Add_Click({ if ($script:Proc -and -not $script:Proc.HasExited) { Stop-Macro } else { Start-Macro } })
$ui.ProbeBtn.Add_Click({ Start-Probe })
$ui.CX.Add_Checked({ $ui.CustomRow.Visibility = 'Visible'; $ui.CustomCycles.Focus(); $ui.CustomCycles.SelectAll() })
$ui.CX.Add_Unchecked({ $ui.CustomRow.Visibility = 'Collapsed' })
$ui.CustomCycles.Add_PreviewTextInput({ $_.Handled = -not ($_.Text -match '^[0-9]+$') })
$win.Add_Closing({
    if ($script:Proc -and -not $script:Proc.HasExited) {
        New-Item -ItemType File -Path $StopFile -Force | Out-Null
        if (-not $script:Proc.WaitForExit(3000)) { try { $script:Proc.Kill() } catch {} }
    }
})

$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(1000)
$SnapFile = Join-Path $Here 'SNAP'
function Save-Snap {
    $root = $win.Content
    $w = [int]$root.ActualWidth; $h = [int]$root.ActualHeight
    if ($w -le 0 -or $h -le 0) { return }
    $bmp = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]($w * 1.5)), ([int]($h * 1.5)), 144, 144, ([Windows.Media.PixelFormats]::Pbgra32)
    $bmp.Render($root)
    $enc = New-Object Windows.Media.Imaging.PngBitmapEncoder
    $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
    $fs = [IO.File]::Create((Join-Path $Here 'snap.png')); $enc.Save($fs); $fs.Close()
}
$timer.Add_Tick({
    $script:Tick++
    if (Test-Path -LiteralPath $SnapFile) { Remove-Item -LiteralPath $SnapFile -Force; try { Save-Snap } catch {} }
    Read-NewLog
    if ($script:Proc) {
        if ($script:Proc.HasExited) { Read-NewLog; On-Exited }
        else {
            $s = Read-Status
            if ($s) { Show-Status $s }
            if ($script:StopAsked -and ((Get-Date) - $script:StopAsked).TotalSeconds -gt 25) {
                try { $script:Proc.Kill() } catch {}
            }
        }
    } elseif ($script:ProbeProc) {
        if ($script:ProbeProc.HasExited) { On-ProbeDone }
    } elseif ($script:Tick % 10 -eq 1) {
        Test-Ld
    }
})

Set-Running $false
Add-LogLine ((Get-Date -Format 'MM-dd HH:mm:ss') + '  창을 열었어요')
Test-Ld
$timer.Start()
$null = $win.ShowDialog()
$timer.Stop()
