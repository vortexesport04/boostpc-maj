# --- mise a jour automatique (augmenter le numero a chaque nouvelle version) ---
$version = 27
$depot = 'https://raw.githubusercontent.com/vortexesport04/boostpc-maj/main'
if ($depot -notmatch '__') {
  $neuf = "$PSCommandPath.new"; $sig = "$PSCommandPath.sig"
  try {
    $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $t = [DateTime]::Now.Ticks
    Invoke-WebRequest "$depot/BoostPC.ps1?t=$t" -OutFile $neuf -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
    Invoke-WebRequest "$depot/BoostPC.sig?t=$t" -OutFile $sig -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
    $octets = [IO.File]::ReadAllBytes($neuf)
    $rsa = New-Object Security.Cryptography.RSACryptoServiceProvider
    $rsa.FromXmlString('<RSAKeyValue><Modulus>jwry30VOT+rDHYGSUXa36/nMTqZSxjusf09rB7gNnISjTguAtL9xaHlRIo1ocESFR1ORBB34RXtNYs3dBMSFS9clsi4D/AiD/GLY5JdU0cvq813gnJ3vnuWLy92+HntlWTgzehOjGX53WzF1OaTZxMN9IIdhN8x2bJ+IIl9MmQi8w36EMQImATwwYtQR9vQvJBvwqiWGdrVl45I/2MsrjR7fsIRUHcXjPMD1W91d4HHT7YMPb+NT4QKP6AeF+snBe8baxBg/BJyNSWRc2MSIdfzhLQmm0Ku1OE/3FWy5MywcBOO0NCbxac0jQ13UfEvdclcrCIj+KFuaurO164+eG+S6I9Du6cg1taB9bqMfMUmOejmO2YeXHPgz/wDZUM/p78OAJ/B5sz2squLPtcrg/4OF3eqxM3NwN6LXXm131yM0gu8OpWy3YD8+Ogq7vOU0g7BR6Z4OuDEibk4sdTu+QqfnhB+UJa8T2QjBJUHHwqh6KX2AMYS+WnFt9xFxZ5k3</Modulus><Exponent>AQAB</Exponent></RSAKeyValue>')
    if ($rsa.VerifyData($octets, 'SHA256', [IO.File]::ReadAllBytes($sig)) -and
        [Text.Encoding]::UTF8.GetString($octets) -match '(?m)^\$version = (\d+)' -and [int]$matches[1] -gt $version) {
      Copy-Item $neuf $PSCommandPath -Force -ErrorAction Stop
      Remove-Item $neuf, $sig -ErrorAction SilentlyContinue
      Start-Process powershell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File `"$PSCommandPath`""
      exit
    }
  } catch {}
  Remove-Item $neuf, $sig -ErrorAction SilentlyContinue
}
Add-Type -AssemblyName PresentationFramework, Microsoft.VisualBasic
try { [Windows.Media.Animation.Timeline]::DesiredFrameRateProperty.OverrideMetadata([Windows.Media.Animation.Timeline], [Windows.FrameworkPropertyMetadata]::new([object]30)) } catch {}
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class Win {
  [DllImport("Magnification.dll")] public static extern bool MagInitialize();
  [DllImport("Magnification.dll")] public static extern bool MagSetFullscreenColorEffect(float[] m);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
  [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h, int i, int v);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
}
"@
trap { [Windows.MessageBox]::Show("$_", 'BoostPC - erreur') | Out-Null; continue }
$logoPng = "$PSScriptRoot\logo.png"
Add-Type -Name Jeu -Namespace BoostPC -MemberDefinition @'
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint id);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, int[] r);
[DllImport("user32.dll")] public static extern int GetSystemMetrics(int i);
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[DllImport("kernel32.dll")] static extern IntPtr OpenProcess(int a, bool b, int id);
[DllImport("kernel32.dll", CharSet=CharSet.Unicode)] static extern bool QueryFullProcessImageName(IntPtr h, int f, System.Text.StringBuilder s, ref int n);
[DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
public static string Chemin(int id) {
  IntPtr h = OpenProcess(0x1000, false, id); if (h == IntPtr.Zero) return null;
  var s = new System.Text.StringBuilder(1024); int n = 1024;
  bool ok = QueryFullProcessImageName(h, 0, s, ref n); CloseHandle(h); return ok ? s.ToString() : null;
}
'@
[void][BoostPC.Jeu]::SetProcessDPIAware()
Add-Type -Name Barre -Namespace BoostPC -MemberDefinition '[DllImport("shell32.dll", CharSet=CharSet.Unicode)] public static extern int SetCurrentProcessExplicitAppUserModelID(string id);'
[void][BoostPC.Barre]::SetCurrentProcessExplicitAppUserModelID('BoostPC.Noel')
function Empreinte($t) {
  $sha = [Security.Cryptography.SHA256]::Create()
  [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes("noel|$t"))).Replace('-', '').Substring(0, 16)
}
# key signee pour ce PC seulement
$lic = Join-Path $env:APPDATA 'BoostPC\activation.txt'
$guid = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64').OpenSubKey('SOFTWARE\Microsoft\Cryptography').GetValue('MachineGuid')
if (-not $guid) { throw 'Impossible d''identifier ce PC.' }
$numero = (Empreinte $guid) -replace '(.{4})(?=.)', '$1-'
function CodeDuPc {
  $sha = [Security.Cryptography.SHA256]::Create()
  $h = $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes('22dfa96a9eb8de4bb490421909dd6ff7|' + ($numero -replace '-', '')))
  -join (0..11 | ForEach-Object { $h[$_] % 10 })
}
function KeyValide($key) { ($key -replace '\D', '') -eq (CodeDuPc) }
$active = (Test-Path $lic) -and (KeyValide ([string](Get-Content $lic -Raw)))
if (-not $active) {
$porte = [Windows.Markup.XamlReader]::Parse(@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="BoostPC" Width="640" Height="610" WindowStyle="None" AllowsTransparency="True" Background="Transparent" WindowStartupLocation="CenterScreen" FontFamily="Bahnschrift">
<Border x:Name="cadre" Margin="20" CornerRadius="28" BorderThickness="3" Background="#F50B0F14">
<Grid><Canvas x:Name="flocs" ClipToBounds="True"/><StackPanel Margin="50,24">
<Image x:Name="img" Width="104" Height="104"/>
<TextBlock x:Name="titre" Text="BOOSTPC NOËL" Foreground="White" FontSize="38" FontWeight="Bold" HorizontalAlignment="Center"/>
<TextBlock Text="ENTREZ VOTRE CODE (version 3)" Foreground="#FFD45C" FontSize="16" HorizontalAlignment="Center" Margin="0,4,0,16"/>
<Border CornerRadius="14" Background="#FF151C26" BorderBrush="#66FFD45C" BorderThickness="1"><TextBox x:Name="code" MaxLength="20" FontSize="30" FontFamily="Consolas" TextAlignment="Center" Height="46" Padding="8" Background="Transparent" BorderThickness="0" Foreground="White" CaretBrush="#FFD45C"/></Border>
<TextBox x:Name="numero" IsReadOnly="True" TextAlignment="Center" FontFamily="Consolas" FontSize="18" Margin="0,10,0,0" Background="Transparent" BorderThickness="0" Foreground="#9FD8B4"/>
<Button x:Name="copier" Content="Copier le numero de ce PC" Background="Transparent" BorderThickness="0" Foreground="#FFD45C" Cursor="Hand"/>
<TextBlock x:Name="msg" Foreground="#FF6B6B" FontSize="15" HorizontalAlignment="Center" Margin="0,10" Height="20"/>
<Button x:Name="valider" IsDefault="True" Height="48" Cursor="Hand" Foreground="White" FontSize="19">
<Button.Template><ControlTemplate TargetType="Button"><Border x:Name="b" CornerRadius="14"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#C8102E" Offset="0"/><GradientStop Color="#0F7A3E" Offset="1"/></LinearGradientBrush></Border.Background><TextBlock Text="🔓  DÉVERROUILLER" Foreground="White" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.8"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Button.Template></Button>
<Button IsCancel="True" Content="Quitter" Margin="0,10" Background="Transparent" BorderThickness="0" Foreground="#8FA9C9"/>
</StackPanel></Grid></Border></Window>
'@)
$cadre = $porte.FindName('cadre'); $code = $porte.FindName('code'); $msg = $porte.FindName('msg'); $porte.FindName('numero').Text = $numero
$porte.FindName('copier').add_Click({ [Windows.Clipboard]::SetText($numero); $msg.Text = 'Numero copie.' })
if (Test-Path $logoPng) { $porte.Icon = $porte.FindName('img').Source = [Windows.Media.Imaging.BitmapFrame]::Create([Uri]$logoPng) }
$choc = New-Object Windows.Media.TranslateTransform; $cadre.RenderTransform = $choc
$bord = [Windows.Markup.XamlReader]::Parse('<LinearGradientBrush xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#FF2D4A" Offset="0"/><GradientStop Color="#FFD45C" Offset="0.5"/><GradientStop Color="#2EE672" Offset="1"/></LinearGradientBrush>')
$tour = New-Object Windows.Media.RotateTransform; $tour.CenterX = 0.5; $tour.CenterY = 0.5; $bord.RelativeTransform = $tour; $cadre.BorderBrush = $bord
$an = New-Object Windows.Media.Animation.DoubleAnimation(0, 360, [Windows.Duration]::new([TimeSpan]::FromSeconds(3))); $an.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever
$tour.BeginAnimation([Windows.Media.RotateTransform]::AngleProperty, $an)
$lueur = New-Object Windows.Media.Effects.DropShadowEffect; $lueur.ShadowDepth = 0; $lueur.BlurRadius = 22; $lueur.Color = [Windows.Media.Colors]::Gold; $porte.FindName('titre').Effect = $lueur
$code.add_TextChanged({ $msg.Text = '' })
$porte.add_MouseLeftButtonDown({ try { $porte.DragMove() } catch {} })
$resultat = @{ok=$false}
foreach ($i in 1..35) {
  $p = New-Object Windows.Shapes.Ellipse; $p.Width = $p.Height = Get-Random -Minimum 2 -Maximum 6; $p.Fill = [Windows.Media.Brushes]::White; $p.Opacity = 0.6
  [Windows.Controls.Canvas]::SetLeft($p, (Get-Random -Maximum 590))
  $an = New-Object Windows.Media.Animation.DoubleAnimation(-10, 420, [Windows.Duration]::new([TimeSpan]::FromSeconds((Get-Random -Minimum 4 -Maximum 10))))
  $an.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever; $an.BeginTime = [TimeSpan]::FromSeconds(-(Get-Random -Maximum 9))
  $p.BeginAnimation([Windows.Controls.Canvas]::TopProperty, $an); [void]$porte.FindName('flocs').Children.Add($p)
}
$porte.FindName('valider').add_Click({
 try {
  $key = $code.Text -replace '\s', ''
  if (KeyValide $key) {
    New-Item (Split-Path $lic) -ItemType Directory -Force | Out-Null
    Set-Content $lic $key
    $resultat.ok = $true; $porte.Close(); return }
  $msg.Text = 'Erreur : ce code ne marche pas sur ce PC.'; $msg.Foreground = [Windows.Media.Brushes]::Salmon
  $an = New-Object Windows.Media.Animation.DoubleAnimation(-14, 14, [Windows.Duration]::new([TimeSpan]::FromMilliseconds(55)))
  $an.AutoReverse = $true; $an.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::new([double]3); $an.FillBehavior = 'Stop'
  $choc.BeginAnimation([Windows.Media.TranslateTransform]::XProperty, $an)
 } catch { $msg.Text = "Erreur : $($_.Exception.Message)" }
})
$porte.add_ContentRendered({ $porte.Activate(); $code.Focus() })
try { [void]$porte.ShowDialog() } catch { [Windows.MessageBox]::Show("$($_.Exception.Message)", 'BoostPC - erreur') | Out-Null }
$porte.Close()
# on relance l'appli à neuf : la fenêtre de key ne peut pas rester à l'écran
if ($resultat.ok) { Start-Process powershell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File `"$PSCommandPath`"" }
exit
}
[Win]::MagInitialize() | Out-Null

$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
 Title="BoostPC Noël" RenderOptions.BitmapScalingMode="HighQuality" UseLayoutRounding="True" Width="1360" Height="780" WindowStyle="None" ResizeMode="CanMinimize" Background="{DynamicResource fondNoel}"
 WindowStartupLocation="CenterScreen" FontFamily="Segoe UI" FontSize="14">
<Window.Resources>
 <LinearGradientBrush x:Key="feu" StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#E5383B" Offset="0"/><GradientStop Color="#9E1530" Offset="1"/></LinearGradientBrush>
 <LinearGradientBrush x:Key="fondNoel" StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#2B0A10" Offset="0"/><GradientStop Color="#0F2A1C" Offset="0.55"/><GradientStop Color="#1C070B" Offset="1"/></LinearGradientBrush>
 <Style TargetType="TextBlock"><Setter Property="Foreground" Value="#F4F2FF"/></Style>
 <Style x:Key="titre" TargetType="TextBlock"><Setter Property="Foreground" Value="#FFE7A0"/><Setter Property="FontFamily" Value="Bahnschrift"/><Setter Property="FontSize" Value="30"/><Setter Property="Margin" Value="0,0,0,16"/></Style>
 <Style x:Key="carte" TargetType="Border"><Setter Property="Background" Value="#E0143324"/><Setter Property="BorderBrush" Value="#99E8C66A"/><Setter Property="BorderThickness" Value="1"/><Setter Property="CornerRadius" Value="18"/><Setter Property="Padding" Value="20"/><Setter Property="Margin" Value="0,0,0,14"/></Style>
 <Style TargetType="Button"><Setter Property="Background" Value="#CC1E5B3A"/><Setter Property="Foreground" Value="White"/><Setter Property="Height" Value="40"/><Setter Property="Margin" Value="0,4,8,4"/><Setter Property="Padding" Value="18,0"/><Setter Property="Cursor" Value="Hand"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
   <Border x:Name="fond" CornerRadius="10" Background="{TemplateBinding Background}" Padding="{TemplateBinding Padding}" RenderTransformOrigin="0.5,0.5"><Border.RenderTransform><ScaleTransform/></Border.RenderTransform><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
   <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="fond" Property="Effect"><Setter.Value><DropShadowEffect Color="#FFD45C" BlurRadius="18" ShadowDepth="0"/></Setter.Value></Setter><Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="fond" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleX)" To="1.05" Duration="0:0:0.15"/><DoubleAnimation Storyboard.TargetName="fond" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleY)" To="1.05" Duration="0:0:0.15"/></Storyboard></BeginStoryboard></Trigger.EnterActions><Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="fond" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleX)" To="1" Duration="0:0:0.15"/><DoubleAnimation Storyboard.TargetName="fond" Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleY)" To="1" Duration="0:0:0.15"/></Storyboard></BeginStoryboard></Trigger.ExitActions></Trigger></ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter></Style>
 <Style TargetType="CheckBox"><Setter Property="Foreground" Value="White"/><Setter Property="Margin" Value="0,8"/><Setter Property="Cursor" Value="Hand"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
   <DockPanel Background="Transparent">
    <Grid DockPanel.Dock="Right" Width="46" Height="24"><Border x:Name="fond" CornerRadius="12" Background="#55FFFFFF"/><Ellipse x:Name="rond" Width="18" Height="18" Margin="3" Fill="White" HorizontalAlignment="Left"/></Grid>
    <ContentPresenter VerticalAlignment="Center"/>
   </DockPanel>
   <ControlTemplate.Triggers><Trigger Property="IsChecked" Value="True"><Setter TargetName="fond" Property="Background" Value="#247A4A"/><Setter TargetName="rond" Property="HorizontalAlignment" Value="Right"/></Trigger></ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter></Style>
 <Style TargetType="RadioButton"><Setter Property="Foreground" Value="White"/><Setter Property="Margin" Value="0,0,8,0"/><Setter Property="Cursor" Value="Hand"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
   <Border x:Name="fond" CornerRadius="10" Background="#30FFFFFF" Padding="24,9"><ContentPresenter/></Border>
   <ControlTemplate.Triggers><Trigger Property="IsChecked" Value="True"><Setter TargetName="fond" Property="Background" Value="#B51F38"/></Trigger></ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter></Style>
 <Style TargetType="Slider"><Setter Property="IsSnapToTickEnabled" Value="True"/><Setter Property="IsMoveToPointEnabled" Value="True"/><Setter Property="Margin" Value="0,2,0,6"/><Setter Property="Background" Value="#55FFFFFF"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Slider">
   <Grid Height="22" Background="Transparent"><Border Height="8" CornerRadius="4" Background="{TemplateBinding Background}"/>
    <Track x:Name="PART_Track"><Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType="Thumb"><Ellipse Width="18" Height="18" Fill="#E8C66A" Stroke="White" StrokeThickness="2"/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb></Track>
   </Grid></ControlTemplate></Setter.Value></Setter></Style>
 <Style TargetType="ProgressBar"><Setter Property="Height" Value="8"/><Setter Property="Background" Value="#55FFFFFF"/><Setter Property="Foreground" Value="#E5383B"/><Setter Property="BorderThickness" Value="0"/></Style>
 <Style TargetType="TabItem"><Setter Property="Cursor" Value="Hand"/><Setter Property="HorizontalContentAlignment" Value="Stretch"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TabItem">
   <Border x:Name="fond" CornerRadius="11" Margin="9,3" Padding="14,13" Background="Transparent" BorderBrush="Transparent" BorderThickness="1"><TextBlock Text="{TemplateBinding Header}" FontSize="14" FontWeight="SemiBold" Foreground="#FFF4D6"/></Border>
   <ControlTemplate.Triggers>
    <Trigger Property="IsSelected" Value="True"><Setter TargetName="fond" Property="Background" Value="#CCB51F38"/><Setter TargetName="fond" Property="BorderBrush" Value="#E8C66A"/><Setter TargetName="fond" Property="BorderThickness" Value="1"/><Setter Property="Foreground" Value="White"/></Trigger>
    <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="fond" Property="Background" Value="#66237A4A"/></Trigger>
   </ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter></Style>
</Window.Resources>
<Grid x:Name="racine">
<Viewbox><DockPanel Width="1360" Height="780">
 <DockPanel x:Name="barre" DockPanel.Dock="Top" Height="52" Background="Transparent" LastChildFill="False">
  <TextBlock x:Name="logo" Text="🎄  BOOSTPC NEON  |  COMPETITIVE EDITION" FontFamily="Bahnschrift" FontSize="24" FontWeight="Bold" Margin="24,0" VerticalAlignment="Center"/>
  <Button x:Name="fermer" DockPanel.Dock="Right" Content="✕" Height="32"/><Button x:Name="plein" DockPanel.Dock="Right" Content="□" Height="32"/><Button x:Name="mini" DockPanel.Dock="Right" Content="—" Height="32"/>
 </DockPanel>
 <TextBlock x:Name="etat" DockPanel.Dock="Bottom" Margin="24,8,24,14" Foreground="#CFE8D6" Text="Prêt." TextWrapping="Wrap"/>
 <Grid DockPanel.Dock="Right">
  <Viewport3D x:Name="scene" Width="410" ClipToBounds="True"/>
  <Border x:Name="panneau" Visibility="Collapsed" Width="386" Margin="0,4,16,4" Padding="18,12" CornerRadius="18" Background="#F22A0B12" BorderBrush="#E8C66A" BorderThickness="2"><StackPanel>
   <DockPanel><Button x:Name="fermerPanneau" DockPanel.Dock="Right" Content="✕" Height="28" Margin="0"/><TextBlock Text="🎄 Personnaliser" FontFamily="Bahnschrift" FontSize="22" Foreground="#FFE7A0"/></DockPanel>
   <Border Height="110" Margin="0,8" CornerRadius="12" Background="#0F2A1C" BorderBrush="#66E8C66A" BorderThickness="1"><ContentControl x:Name="apercu" Width="100" Height="100"/></Border>
   <Grid x:Name="nuancier" Width="340" Height="140" Cursor="Cross" Background="Transparent">
    <Rectangle x:Name="fondTeinte" Fill="#00FFC8"/>
    <Rectangle><Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#FFFFFFFF" Offset="0"/><GradientStop Color="#00FFFFFF" Offset="1"/></LinearGradientBrush></Rectangle.Fill></Rectangle>
    <Rectangle><Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#00000000" Offset="0"/><GradientStop Color="#FF000000" Offset="1"/></LinearGradientBrush></Rectangle.Fill></Rectangle>
    <Canvas IsHitTestVisible="False"><Ellipse x:Name="repere" Width="14" Height="14" Stroke="White" StrokeThickness="2"/></Canvas>
   </Grid>
   <Slider x:Name="teinte" Width="340" Minimum="0" Maximum="360" Margin="0,8"><Slider.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#FF0000" Offset="0"/><GradientStop Color="#FFE600" Offset="0.167"/><GradientStop Color="#00FFC8" Offset="0.333"/><GradientStop Color="#00FFFF" Offset="0.5"/><GradientStop Color="#0000FF" Offset="0.667"/><GradientStop Color="#FF00FF" Offset="0.833"/><GradientStop Color="#FF0000" Offset="1"/></LinearGradientBrush></Slider.Background></Slider>
   <DockPanel><TextBlock Text="Code couleur " VerticalAlignment="Center"/><TextBox x:Name="hexa" Height="30" Padding="6,4" Background="#12301F" Foreground="White" BorderBrush="#88E8C66A"/></DockPanel>
   <WrapPanel x:Name="pastilles" Margin="0,10,0,4"/>
   <TextBlock Text="{Binding Value, ElementName=taille, StringFormat=Taille : {0:F0}}"/><Slider x:Name="taille" Minimum="8" Maximum="80" Value="24"/>
   <TextBlock Text="{Binding Value, ElementName=ep, StringFormat=Épaisseur : {0:F0}}"/><Slider x:Name="ep" Minimum="1" Maximum="6" Value="2"/>
  </StackPanel></Border>
 </Grid>
 <TabControl x:Name="onglets" Background="Transparent" BorderThickness="0" Margin="8,4,8,0">
  <TabControl.Template><ControlTemplate TargetType="TabControl">
   <Grid><Grid.ColumnDefinitions><ColumnDefinition Width="218"/><ColumnDefinition/></Grid.ColumnDefinitions>
    <Border Grid.Column="0" Margin="8,8,8,12" CornerRadius="18" Background="#DD2A0B12" BorderBrush="#66E8C66A" BorderThickness="1">
     <DockPanel LastChildFill="True"><StackPanel DockPanel.Dock="Top" Margin="16,18,12,16"><Image Source="__LOGO__" Width="96" Height="96" Margin="0,0,0,8"/><TextBlock Text="BOOSTPC" FontFamily="Bahnschrift" FontSize="23" FontWeight="Bold" Foreground="#E8C66A"/><TextBlock Text="GAMING CONTROL CENTER" FontSize="9" Foreground="#9FD8B4" Margin="1,3,0,0"/><Border Height="1" Background="#66E8C66A" Margin="0,14,0,3"/></StackPanel><StackPanel IsItemsHost="True" Margin="0,0,0,8"/></DockPanel>
    </Border><ContentPresenter Grid.Column="1" Margin="14,4,24,0" ContentSource="SelectedContent"/></Grid>
  </ControlTemplate></TabControl.Template>
  <TabItem Header="⌂  Accueil"><ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel>
   <TextBlock Style="{StaticResource titre}" Text="Bienvenue dans BoostPC Neon"/>
   <Border Style="{StaticResource carte}"><StackPanel><TextBlock x:Name="cpu"/><TextBlock x:Name="gpu" Margin="0,6,0,0"/></StackPanel></Border>
   <Border Style="{StaticResource carte}"><StackPanel><TextBlock x:Name="ramT" Margin="0,0,0,8"/><ProgressBar x:Name="ram"/></StackPanel></Border>
   <Border Style="{StaticResource carte}"><StackPanel><TextBlock x:Name="dskT" Margin="0,0,0,8"/><ProgressBar x:Name="dsk"/></StackPanel></Border>
   <Button x:Name="go" Content="⚡  BOOSTER MON PC" Height="60" FontSize="22" FontFamily="Bahnschrift" Background="{StaticResource feu}"/>
   <Button x:Name="raccourci" Content="Créer un raccourci sur le Bureau"/>
  </StackPanel></ScrollViewer></TabItem>
  <TabItem Header="🚀  Boost FPS"><ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel>
   <TextBlock Style="{StaticResource titre}" Text="Boost FPS"/>
   <Border Style="{StaticResource carte}"><StackPanel>
    <CheckBox x:Name="o1" IsChecked="True" Content="Plan d’alimentation BoostPC (performances max)"/><CheckBox x:Name="o2" IsChecked="True" Content="Mode jeu de Windows"/>
    <CheckBox x:Name="o3" IsChecked="True" Content="Couper l’enregistrement Xbox"/><CheckBox x:Name="o4" IsChecked="True" Content="Couper la transparence"/>
    <CheckBox x:Name="bHz" IsChecked="True" Content="Écran à sa fréquence maximale (Hz)"/><CheckBox x:Name="bGpu" IsChecked="True" Content="(jeu) sur la carte graphique la plus puissante"/>
    <CheckBox x:Name="bIni" IsChecked="True" Content="(jeu) en graphismes minimum"/><CheckBox x:Name="bSouris" IsChecked="True" Content="Souris sans accélération"/>
   </StackPanel></Border>
   <Button x:Name="diag" Content="🔍 Analyser mon PC" Height="40"/><Button x:Name="maxi" Content="🚀 BOOST FPS MAX (tout appliquer)" Height="56" FontSize="20" Background="{StaticResource feu}"/><Button x:Name="appliquer" Content="🚀  ACTIVER LE BOOST FPS" Background="{StaticResource feu}"/><Button x:Name="annuler" Content="Annuler le boost"/>
   <Button x:Name="fermerApps" Content="Fermer les applis lourdes"/><Button x:Name="nettoyer" Content="Nettoyer les fichiers temporaires"/>
  </StackPanel></ScrollViewer></TabItem>
  <TabItem Header="⚡  Ping &amp; latence"><ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel>
   <TextBlock Style="{StaticResource titre}" Text="Mode 0 délai"/>
   <Button x:Name="zero" Content="⚡  OPTIMISER &amp; DIAGNOSTIQUER" Height="60" FontSize="22" FontFamily="Bahnschrift" Background="{StaticResource feu}"/>
   <Button x:Name="zeroOff" Content="Désactiver" Margin="0,4,8,12"/>
   <Border Style="{StaticResource carte}"><TextBlock x:Name="zeroRes" TextWrapping="Wrap" Text="Objectif : réduire la latence sans réglages miracles. Lance les mesures, repère les pertes et compare le ping au repos et sous charge. Le ping réel dépend aussi de ton FAI et du serveur de jeu."/></Border>
   <Border Style="{StaticResource carte}"><TextBlock TextWrapping="Wrap" LineHeight="23" Text="Le bouton fait tout seul : alimentation performance, accélération souris coupée, carte réseau, cache DNS, OneDrive et téléchargements Windows en pause.&#10;Dans ton jeu, si l’option existe : NVIDIA Reflex ou AMD Anti-Lag activé, VSync désactivée, serveur le plus proche. Câble Ethernet plutôt que Wi-Fi."/></Border>
   <WrapPanel><Button x:Name="carte" Content="Optimiser la carte réseau (admin)"/><Button x:Name="carteOff" Content="Remettre la carte réseau"/></WrapPanel>
   <WrapPanel><Button x:Name="ecranHz" Content="Fréquence de l’écran"/><Button x:Name="partage" Content="Partage des mises à jour"/></WrapPanel>
  </StackPanel></ScrollViewer></TabItem>
  <TabItem Header="🌐  Réseau"><ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel>
   <TextBlock Style="{StaticResource titre}" Text="Réseau &amp; stabilité"/>
   <Border Style="{StaticResource carte}"><StackPanel><TextBlock Text="Ping en direct — serveur France"/><TextBlock x:Name="directT" Text="…" FontSize="30" FontFamily="Bahnschrift" Foreground="#55E6A5"/><Canvas Height="70"><Polyline x:Name="courbe" Stroke="#55E6A5" StrokeThickness="2"/></Canvas></StackPanel></Border>
   <Border Style="{StaticResource carte}"><StackPanel>
    <TextBlock FontSize="17" FontWeight="Bold" Text="Mesure ping, jitter et pertes"/>
    <TextBlock TextWrapping="Wrap" Foreground="#CFE8D6" Margin="0,6,0,12" Text="Test indépendant vers une adresse choisie. Par défaut : Cloudflare DNS (1.1.1.1). Ce test ne représente pas directement le ping de ton serveur de jeu."/>
    <TextBlock Text="Adresse à tester (IP ou nom DNS)"/>
    <TextBox x:Name="pingHost" Text="1.1.1.1" Height="34" Padding="8" Margin="0,5,0,10" Background="#12301F" Foreground="White" BorderBrush="#88E8C66A"/>
    <WrapPanel><Button x:Name="pingTest" Content="Lancer 30 mesures" Background="{StaticResource feu}"/><Button x:Name="reseauInfo" Content="Analyser ma connexion"/><Button x:Name="regions" Content="Tester le ping vers l’Europe"/></WrapPanel>
    <TextBlock x:Name="pingResult" Text="Aucune mesure effectuée." TextWrapping="Wrap" Margin="0,12,0,0" FontSize="14"/>
   </StackPanel></Border>
   <Border Style="{StaticResource carte}"><StackPanel>
    <TextBlock FontSize="17" FontWeight="Bold" Text="Diagnostic Ethernet"/>
    <TextBlock x:Name="reseauDetails" Text="Clique sur « Analyser ma connexion » pour lire la carte réseau, la passerelle, les DNS et le débit du lien." TextWrapping="Wrap" Margin="0,8,0,0"/>
   </StackPanel></Border>
   <Border Style="{StaticResource carte}"><StackPanel>
    <TextBlock FontSize="17" FontWeight="Bold" Text="Bufferbloat — test sous charge"/>
    <TextBlock TextWrapping="Wrap" Margin="0,7,0,10" Text="Compare le ping au repos puis pendant un test de débit. Si le ping augmente fortement sous charge, le routeur ou la box peut saturer sa file d’attente. Test indicatif, pas une mesure faite dans le jeu."/>
    <Button x:Name="bufferTest" Content="Ouvrir le test de latence sous charge"/>
   </StackPanel></Border>
  </StackPanel></ScrollViewer></TabItem>
  <TabItem Header="🎯  Boost aim"><ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel>
   <TextBlock Style="{StaticResource titre}" Text="Boost aim"/>
   <Border Style="{StaticResource carte}"><StackPanel>
    <DockPanel><Image x:Name="aimLogo" Width="56" Height="56" Margin="0,0,14,0"/><TextBlock x:Name="aimNom" VerticalAlignment="Center" FontSize="20" FontWeight="Bold" Text="Lance un jeu"/></DockPanel>
    <Button x:Name="aimBoost" Content="Booster" Height="48"/>
    <TextBlock x:Name="aimEtat" TextWrapping="Wrap" Text="Coupe l’accélération de la souris pour un geste régulier. Ne déplace jamais ta visée."/>
   </StackPanel></Border>
   <Border Style="{StaticResource carte}"><StackPanel>
    <TextBlock FontSize="17" FontWeight="Bold" Text="Profil de ta machine"/>
    <TextBlock x:Name="latencyHardware" Text="Informations matérielles en attente." TextWrapping="Wrap"/>
    <Button x:Name="refreshHardware" Content="Actualiser le diagnostic matériel"/>
   </StackPanel></Border>
   <Border Style="{StaticResource carte}"><StackPanel>
    <TextBlock FontSize="17" FontWeight="Bold" Text="Checklist jeux — faible latence"/>
    <CheckBox x:Name="latReflex" Content="NVIDIA Reflex / AMD Anti-Lag activé (dans le jeu)"/>
    <CheckBox x:Name="latVsync" Content="V-Sync désactivée pour le profil compétitif"/>
    <CheckBox x:Name="latEthernet" IsChecked="True" Content="Ethernet connecté, téléchargements suspendus"/>
    <CheckBox x:Name="latShaders" Content="Shaders compilés / première partie DX12 écartée"/>
    <CheckBox x:Name="latCap" Content="Cap FPS testé avec VRR (ex. 237 FPS à 240 Hz)"/>
    <TextBlock TextWrapping="Wrap" Foreground="#CFE8D6" Margin="0,8,0,0" Text="Ces cases sont un suivi manuel : l’application ne peut pas lire les options internes des jeux."/>
    <Button x:Name="fortniteConfig" Visibility="Collapsed" Content="Ouvrir le dossier de configuration Fortnite"/>
   </StackPanel></Border>
   <Border Style="{StaticResource carte}"><StackPanel>
    <TextBlock FontSize="17" FontWeight="Bold" Text="Mesurer le rendu et l’entrée"/>
    <TextBlock TextWrapping="Wrap" Margin="0,7,0,8" Text="Le ping réseau, le frametime et le délai entrée-écran sont trois mesures différentes. Utilise CapFrameX / PresentMon pour les frametimes et un Reflex Analyzer compatible pour la latence système."/>
    <Button x:Name="capFrameLink" Content="Informations CapFrameX / PresentMon"/>
    <Button x:Name="gameVisuals" Content="Activer le mode jeu discret" Background="{StaticResource feu}" Height="48"/>
    <TextBlock TextWrapping="Wrap" Foreground="#CFE8D6" Text="Ce mode masque le sapin 3D et les flocons animés pendant le jeu pour réduire le travail graphique de BoostPC. Tu peux réactiver le décor après la partie."/>
   </StackPanel></Border>
  </StackPanel></ScrollViewer></TabItem>
  <TabItem Header="🎨  Couleurs"><ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel>
   <TextBlock Style="{StaticResource titre}" Text="Couleurs du jeu"/>
   <WrapPanel Margin="0,0,0,10"><Button x:Name="pNormal" Content="Normal"/><Button x:Name="pVif" Content="Vif"/><Button x:Name="pComp" Content="Compétitif"/><Button x:Name="pNuit" Content="Nuit"/></WrapPanel>
   <TextBlock Text="{Binding Value, ElementName=sat, StringFormat=Saturation : {0:F0}}"/><Slider x:Name="sat" Minimum="50" Maximum="200" Value="100"/>
   <TextBlock Text="{Binding Value, ElementName=con, StringFormat=Contraste : {0:F0}}"/><Slider x:Name="con" Minimum="70" Maximum="140" Value="100"/>
   <TextBlock Text="{Binding Value, ElementName=lum, StringFormat=Luminosité : {0:F0}}"/><Slider x:Name="lum" Minimum="-15" Maximum="15" Value="0"/>
   <TextBlock Text="{Binding Value, ElementName=rou, StringFormat=Rouge : {0:F0}}"/><Slider x:Name="rou" Minimum="50" Maximum="150" Value="100"/>
   <TextBlock Text="{Binding Value, ElementName=ver, StringFormat=Vert : {0:F0}}"/><Slider x:Name="ver" Minimum="50" Maximum="150" Value="100"/>
   <TextBlock Text="{Binding Value, ElementName=ble, StringFormat=Bleu : {0:F0}}"/><Slider x:Name="ble" Minimum="50" Maximum="150" Value="100"/>
  </StackPanel></ScrollViewer></TabItem>
  <TabItem x:Name="tabViseur" Header="✚  Crosshair"><ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel>
   <TextBlock Style="{StaticResource titre}" Text="🎯 Choisis ton crosshair"/>
   <CheckBox x:Name="voir" Content="Afficher le crosshair au centre de l’écran" Margin="0,0,0,12"/>
   <ScrollViewer Height="540" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled"><WrapPanel x:Name="galerie"/></ScrollViewer>
  </StackPanel></ScrollViewer></TabItem>
  <TabItem Header="🧰  Outils"><ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel>
   <TextBlock Style="{StaticResource titre}" Text="Outils PC"/><WrapPanel x:Name="outils"/>
   <Border Style="{StaticResource carte}" Margin="0,8,0,0"><TextBlock x:Name="res" Text="Les résultats s’affichent ici." TextWrapping="Wrap"/></Border>
  </StackPanel></ScrollViewer></TabItem>
 </TabControl>
</DockPanel></Viewbox><Canvas x:Name="neige" IsHitTestVisible="False" ClipToBounds="True"/></Grid></Window>
'@
$xaml = $xaml.Replace('__LOGO__', [Security.SecurityElement]::Escape(([Uri]$logoPng).AbsoluteUri))
$w = [Windows.Markup.XamlReader]::Parse($xaml)
$w.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([Uri]$logoPng)
foreach ($m in [regex]::Matches($xaml, 'x:Name="(\w+)"')) { $n = $m.Groups[1].Value; Set-Variable $n $w.FindName($n) }

$dossier = Join-Path $env:APPDATA 'BoostPC'
New-Item $dossier -ItemType Directory -Force | Out-Null
$sauve = Join-Path $dossier 'sauvegarde.json'
$config = Join-Path $dossier 'config.json'
$cles = @(
  @{S='o3'; P='HKCU:\Software\Microsoft\GameBar'; N='UseNexusForGameBarEnabled'; V=0},
  @{S='o3'; P='HKCU:\System\GameConfigStore'; N='GameDVR_Enabled'; V=0},
  @{S='o3'; P='HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR'; N='AppCaptureEnabled'; V=0},
  @{S='o2'; P='HKCU:\Software\Microsoft\GameBar'; N='AutoGameModeEnabled'; V=1},
  @{S='o4'; P='HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'; N='EnableTransparency'; V=0},
  @{S='o3'; P='HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR'; N='HistoricalCaptureEnabled'; V=0},
  @{S='o3'; P='HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications'; N='GlobalUserDisabled'; V=1},
  @{S='o4'; P='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects'; N='VisualFXSetting'; V=2}
)
function Dire($t) { $etat.Text = $t }
Add-Type @"
using System; using System.Runtime.InteropServices;
public static class Ecran {
 [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Ansi)] public struct DM {
  [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string name;
  public short spec, drv, size, extra; public int fields, x, y, orient, fix; public short color, duplex, yres, tt, collate;
  [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string form;
  public short dpi; public int bpp, w, h, flags, freq, a, b, c, d, e, f, g, i; }
 [DllImport("user32.dll")] static extern bool EnumDisplaySettings(string n, int m, ref DM d);
 [DllImport("user32.dll")] static extern int ChangeDisplaySettings(ref DM d, int f);
 static DM Lire() { DM d = new DM(); d.size = (short)Marshal.SizeOf(typeof(DM)); EnumDisplaySettings(null, -1, ref d); return d; }
 public static int Actuel() { return Lire().freq; }
 public static int Max() { DM c = Lire(), m = Lire(); int best = c.freq;
  for (int n = 0; EnumDisplaySettings(null, n, ref m); n++) if (m.w == c.w && m.h == c.h && m.bpp == c.bpp && m.freq > best) best = m.freq;
  return best; }
 public static bool Regler(int hz) { DM c = Lire(); c.freq = hz; c.fields = 0x400000; return ChangeDisplaySettings(ref c, 2) == 0 && ChangeDisplaySettings(ref c, 1) == 0; }
}
"@
Add-Type @"
using System.Runtime.InteropServices;
public static class Souris { [DllImport("user32.dll")] public static extern bool SystemParametersInfo(int a, int b, int[] p, int f); }
"@
$fichierMax = Join-Path $dossier 'max.json'
$copieIni = Join-Path $dossier 'fortnite.bak'
$ini = Join-Path $env:LOCALAPPDATA 'FortniteGame\Saved\Config\WindowsClient\GameUserSettings.ini'
$cleGpu = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
$fGpu = Join-Path $dossier 'gpu.json'
$rbx = Join-Path $env:LOCALAPPDATA 'Roblox\GlobalBasicSettings_13.xml'
$copieRbx = Join-Path $dossier 'roblox.bak'
$partie = @{nom=$null; exe=$null}
function Retenir($nom, $val) {
  $av = @{}
  if (Test-Path $fGpu) { (Get-Content $fGpu -Raw | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $av[$_.Name] = $_.Value } }
  if (-not (Test-Path $cleGpu)) { New-Item $cleGpu -Force | Out-Null }
  if (-not $av.ContainsKey($nom)) { $av[$nom] = (Get-ItemProperty $cleGpu).$nom; $av | ConvertTo-Json | Set-Content $fGpu }
  New-ItemProperty $cleGpu -Name $nom -Value $val -PropertyType String -Force | Out-Null
}
function BoostMax {
  $av = @{souris=$null; hz=$null; exe=$null; gpu=$null; plan=$null}
  if (Test-Path $fichierMax) { $j = Get-Content $fichierMax -Raw | ConvertFrom-Json; foreach ($k in @($av.Keys)) { $av[$k] = $j.$k } }
  $notes = @()
  try {
    if ($o1.IsChecked) {
      if (-not $av.plan) {
        $id = [guid]::NewGuid().ToString()
        powercfg /duplicatescheme SCHEME_MIN $id | Out-Null
        if ($LASTEXITCODE -ne 0) { powercfg /duplicatescheme SCHEME_BALANCED $id | Out-Null }
        if ($LASTEXITCODE -eq 0) { $av.plan = $id; powercfg /changename $id BoostPC }
      }
      if ($av.plan) {
        powercfg /setacvalueindex $av.plan SUB_PCIEXPRESS ASPM 0
        powercfg /setacvalueindex $av.plan 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0
        powercfg /setacvalueindex $av.plan 19cbb8fa-5279-450e-9fac-8a3d5fedd0c1 12bbebe6-58d6-4636-95bb-3217ef867c1a 0
        powercfg /setactive $av.plan
      } else { $notes += 'Plan d''alimentation refusé par ce PC.' }
    }
    if ($bSouris.IsChecked) {
      $m = New-Object 'int[]' 3; [void][Souris]::SystemParametersInfo(3, 0, $m, 0)
      if ($null -eq $av.souris) { $av.souris = $m }
      [void][Souris]::SystemParametersInfo(4, 0, [int[]](0,0,0), 3)
    }
    if ($bHz.IsChecked) {
      $max = [Ecran]::Max(); $cur = [Ecran]::Actuel()
      if ($max -gt $cur) { if ([Ecran]::Regler($max)) { if (-not $av.hz) { $av.hz = $cur }; $notes += "Écran : $cur → $max Hz." } }
      else { $notes += "Écran déjà à $cur Hz." }
    }
    if ($bGpu.IsChecked) {
      $exes = @($partie.exe)
      $liste = 'C:\ProgramData\Epic\UnrealEngineLauncher\LauncherInstalled.dat'
      if (Test-Path $liste) { foreach ($f in (Get-Content $liste -Raw | ConvertFrom-Json).InstallationList | Where-Object { $_.AppName -eq 'Fortnite' }) { $exes += Join-Path $f.InstallLocation 'FortniteGame\Binaries\Win64\FortniteClient-Win64-Shipping.exe' } }
      foreach ($x in $exes | Where-Object { $_ } | Select-Object -Unique) { Retenir $x 'GpuPreference=2;' }
    }
    if ($bIni.IsChecked -and (Test-Path $rbx)) {
      if (Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue) { $notes += 'Ferme Roblox puis relance le boost pour ses graphismes.' }
      else {
        if (-not (Test-Path $copieRbx)) { Copy-Item $rbx $copieRbx }
        $t = [IO.File]::ReadAllText($rbx) -replace '(name="SavedQualityLevel">)\d+', '${1}1'
        [IO.File]::WriteAllText($rbx, $t); $notes += 'Graphismes Roblox au minimum.'
      }
    }
    if ($bIni.IsChecked) {
      if (Get-Process FortniteClient-Win64-Shipping -ErrorAction SilentlyContinue) { $notes += 'Ferme Fortnite puis relance le boost pour les graphismes.' }
      elseif (Test-Path $ini) {
        if (-not (Test-Path $copieIni)) { Copy-Item $ini $copieIni }
        $t = [IO.File]::ReadAllText($ini)
        $v = @{FullscreenMode='0'; LastConfirmedFullscreenMode='0'; PreferredFullscreenMode='0'; bShowFPS='True'; bUseVSync='False'; FrameRateLimit='0.000000'; bMotionBlur='False'; bShowGrass='False'; 'sg.ShadowQuality'='0'; 'sg.PostProcessQuality'='0'; 'sg.EffectsQuality'='0'; 'sg.TextureQuality'='0'; 'sg.FoliageQuality'='0'; 'sg.AntiAliasingQuality'='0'; 'sg.ViewDistanceQuality'='0'; 'sg.GlobalIlluminationQuality'='0'; 'sg.ReflectionQuality'='0'; 'sg.ShadingQuality'='0'; 'sg.ResolutionQuality'='75'}
        foreach ($k in $v.Keys) { $t = $t -replace "(?m)^($([regex]::Escape($k)))=[^\r\n]*", ('${1}=' + $v[$k]) }
        [IO.File]::WriteAllText($ini, $t); $notes += 'Graphismes Fortnite au minimum, résolution 3D à 75 %.'
      } else { $notes += 'Réglages Fortnite introuvables : lance le jeu une fois.' }
    }
  } catch { $notes += "Erreur : $($_.Exception.Message)" }
  $av | ConvertTo-Json | Set-Content $fichierMax
  $notes -join ' '
}
function AnnulerMax {
  if (Test-Path $copieRbx) { Copy-Item $copieRbx $rbx -Force; Remove-Item $copieRbx }
  if (Test-Path $fGpu) {
    foreach ($r in (Get-Content $fGpu -Raw | ConvertFrom-Json).PSObject.Properties) {
      if ($r.Value) { Set-ItemProperty $cleGpu -Name $r.Name -Value $r.Value } else { Remove-ItemProperty $cleGpu -Name $r.Name -ErrorAction SilentlyContinue }
    }
    Remove-Item $fGpu
  }
  if (Test-Path $copieIni) { Copy-Item $copieIni $ini -Force; Remove-Item $copieIni }
  if (-not (Test-Path $fichierMax)) { return }
  $av = Get-Content $fichierMax -Raw | ConvertFrom-Json
  if ($av.souris) { [void][Souris]::SystemParametersInfo(4, 0, [int[]]$av.souris, 3) }
  if ($av.hz) { [Ecran]::Regler([int]$av.hz) | Out-Null }
  if ($av.exe) { if ($av.gpu) { Set-ItemProperty $cleGpu -Name $av.exe -Value $av.gpu } else { Remove-ItemProperty $cleGpu -Name $av.exe -ErrorAction SilentlyContinue } }
  if ($av.plan) { powercfg /delete $av.plan }
  Remove-Item $fichierMax
}
function Booster {
  $old = $null; if (Test-Path $sauve) { $old = Get-Content $sauve -Raw | ConvertFrom-Json }
  $plan = $old.plan
  if (-not $old -and "$(powercfg /getactivescheme)" -match '([0-9a-f]{8}-[0-9a-f-]{27})') { $plan = $matches[1] }
  $avant = @($old.cles | Where-Object { $_ }) + @(foreach ($c in $cles) {
    if (-not ($old.cles | Where-Object { $_.P -eq $c.P -and $_.N -eq $c.N })) { @{P=$c.P; N=$c.N; V=(Get-ItemProperty $c.P -Name $c.N -ErrorAction SilentlyContinue).($c.N)} } })
  @{plan=$plan; cles=@($avant)} | ConvertTo-Json -Depth 4 | Set-Content $sauve
  foreach ($c in $cles) {
    if (-not (Get-Variable $c.S -ValueOnly).IsChecked) { continue }
    if (-not (Test-Path $c.P)) { New-Item $c.P -Force | Out-Null }
    New-ItemProperty $c.P -Name $c.N -Value $c.V -PropertyType DWord -Force | Out-Null
  }
  $msg = 'Boost appliqué.'
  $msg = "$msg $(BoostMax)"
  Dire $msg
}
$fond = 'chrome','msedge','firefox','opera','brave','Spotify','OneDrive','EpicGamesLauncher'
$fAdmin = Join-Path $dossier 'admin.json'
$kHags = 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers'
$kHvci = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity'
function Lance($cmd) {
  Start-Process powershell -Verb RunAs -WindowStyle Hidden -ErrorAction Stop -ArgumentList '-NoProfile', '-Command', "`"$cmd`""
}
function Elever($cmd) { try { Lance $cmd; $true } catch { $false } }
function Analyser {
  $c = @()
  $barrettes = @(Get-CimInstance Win32_PhysicalMemory)
  $total = [math]::Round(($barrettes | Measure-Object Capacity -Sum).Sum / 1GB)
  if ($total -lt 16) { $c += "Mémoire : $total Go. Passer à 16 Go aiderait beaucoup." }
  if ($barrettes.Count -eq 1) { $c += "Une seule barrette détectée : en ajouter une identique (si possible) peut donner plus de FPS." }
  $r = $barrettes[0]
  if (($r.SMBIOSMemoryType -eq 26 -and $r.ConfiguredClockSpeed -le 2666) -or ($r.SMBIOSMemoryType -eq 34 -and $r.ConfiguredClockSpeed -le 4800)) { $c += "Mémoire à $($r.ConfiguredClockSpeed) MT/s : vérifie que XMP/EXPO est activé dans le BIOS." }
  $cartesG = @(Get-CimInstance Win32_VideoController)
  if ($cartesG | Where-Object { $_.DriverDate -and $_.DriverDate -lt (Get-Date).AddMonths(-6) }) { $c += "Un pilote graphique a plus de 6 mois : cherche une mise à jour." }
  if ($cartesG | Where-Object { $_.CurrentRefreshRate -and $_.CurrentRefreshRate -le 60 }) { $c += "Écran à 60 Hz : s'il peut monter plus haut, règle-le dans Paramètres > Affichage." }
  if (Get-PhysicalDisk | Where-Object MediaType -eq 'HDD') { $c += "Disque dur détecté : installe de préférence tes jeux sur un SSD." }
  if (Get-NetAdapter -Physical | Where-Object { $_.Status -eq 'Up' -and $_.PhysicalMediaType -match '802\.11' }) { $c += "Wi-Fi : un câble Ethernet donne un ping plus stable." }
  $d = Get-PSDrive C
  if ($d.Free / ($d.Free + $d.Used) -lt 0.15) { $c += "Disque C presque plein : libère de la place." }
  if (Get-CimInstance Win32_Battery) { $c += "PC portable : joue branché, avec les aérations dégagées." }
  if (-not $c) { $c = @("Aucun gros frein détecté : les gains restants viennent surtout des réglages du jeu.") }
  [Windows.MessageBox]::Show(($c -join "`n`n"), 'BoostPC - analyse de ton PC') | Out-Null
}
function BoostMaxi {
  if (Get-CimInstance Win32_Battery | Where-Object BatteryStatus -eq 1) { [Windows.MessageBox]::Show('Branche le chargeur avant de booster.', 'BoostPC') | Out-Null; return }
  if ([Windows.MessageBox]::Show("Appliquer tous les réglages FPS ? Les graphismes du jeu seront mis au minimum. Une autorisation administrateur sera demandée.", 'BoostPC', 'YesNo') -ne 'Yes') { return }
  foreach ($c in $o1,$o2,$o3,$o4,$bSouris,$bHz,$bGpu,$bIni) { $c.IsChecked = $true }
  Booster
  $coupe = [Windows.MessageBox]::Show("Désactiver aussi l'Intégrité de la mémoire ? Cela peut donner plus de FPS, mais le PC sera MOINS protégé contre les virus, et certains anti-triche l'exigent. Annulable avec le bouton d'annulation.", 'BoostPC - sécurité', 'YesNo', 'Warning') -eq 'Yes'
  $a = $null; if (Test-Path $fAdmin) { $a = Get-Content $fAdmin -Raw | ConvertFrom-Json }
  if (-not $a) { $a = [pscustomobject]@{hags=(Get-ItemProperty $kHags -ErrorAction SilentlyContinue).HwSchMode; hvci=(Get-ItemProperty $kHvci -ErrorAction SilentlyContinue).Enabled; coupe=$false} }
  if ($coupe) { $a.coupe = $true }
  $a | ConvertTo-Json | Set-Content $fAdmin
  $cmd = "Checkpoint-Computer -Description BoostPC -RestorePointType MODIFY_SETTINGS -ErrorAction SilentlyContinue"
  if ($coupe) { $cmd += "; if (Test-Path '$kHvci') { Set-ItemProperty '$kHvci' Enabled 0 -Type DWord }" }
  if (Elever $cmd) { Dire 'BOOST FPS MAX lancé. Attends une minute, puis redémarre le PC.' } else { Dire 'Autorisation administrateur refusée : réglages de base seulement.' }
}
function AnnulerAdmin {
  if (-not (Test-Path $fAdmin)) { return }
  $a = Get-Content $fAdmin -Raw | ConvertFrom-Json
  if ($null -eq $a.hags) { $cmd = "Remove-ItemProperty '$kHags' HwSchMode -ErrorAction SilentlyContinue" } else { $cmd = "Set-ItemProperty '$kHags' HwSchMode $([int]$a.hags) -Type DWord" }
  if ($a.coupe) {
    if ($null -eq $a.hvci) { $cmd += "; Remove-ItemProperty '$kHvci' Enabled -ErrorAction SilentlyContinue" } else { $cmd += "; Set-ItemProperty '$kHvci' Enabled $([int]$a.hvci) -Type DWord" }
  }
  if (Elever $cmd) { Remove-Item $fAdmin }
}
function Annuler {
  AnnulerAdmin
  Clic $carteOff
  Get-Process $fond -ErrorAction SilentlyContinue | Where-Object { $_.PriorityClass -eq 'BelowNormal' } | ForEach-Object { try { $_.PriorityClass = 'Normal' } catch {} }
  if (-not (Test-Path $sauve)) { Dire 'Rien à annuler.'; return }
  $s = Get-Content $sauve -Raw | ConvertFrom-Json
  foreach ($c in $s.cles) {
    if ($null -eq $c.V) { Remove-ItemProperty $c.P -Name $c.N -ErrorAction SilentlyContinue }
    else { Set-ItemProperty $c.P -Name $c.N -Value ([int]$c.V) }
  }
  if ($s.plan) { powercfg /setactive $s.plan }
  Remove-Item $sauve
  AnnulerMax
  Dire 'Réglages d''avant remis.'
}
function Nettoyer {
  if ([Windows.MessageBox]::Show('Supprimer les fichiers temporaires de plus d''un jour ?', 'BoostPC', 'YesNo') -ne 'Yes') { return }
  $limite = (Get-Date).AddDays(-1); $total = 0
  $pile = New-Object System.Collections.Stack; $pile.Push($env:TEMP)
  while ($pile.Count) {
    foreach ($i in Get-ChildItem -LiteralPath $pile.Pop() -Force -ErrorAction SilentlyContinue) {
      if ($i.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
      if ($i.PSIsContainer) { $pile.Push($i.FullName) }
      elseif ($i.LastWriteTime -lt $limite) {
        $t = $i.Length
        Remove-Item -LiteralPath $i.FullName -Force -ErrorAction SilentlyContinue
        if ($?) { $total += $t }
      }
    }
  }
  Dire ("{0:N0} Mo libérés." -f ($total / 1MB))
}
function Couleurs {
  $s = $sat.Value / 100; $c = $con.Value / 100
  $gain = @(($rou.Value / 100), ($ver.Value / 100), ($ble.Value / 100))
  $poids = @(0.2126, 0.7152, 0.0722)
  $m = New-Object 'single[]' 25
  for ($i = 0; $i -lt 3; $i++) { for ($j = 0; $j -lt 3; $j++) {
    $x = (1 - $s) * $poids[$i]
    if ($i -eq $j) { $x += $s }
    $m[$i * 5 + $j] = $x * $gain[$j] * $c
  } }
  for ($j = 0; $j -lt 3; $j++) { $m[20 + $j] = 0.5 * (1 - $c) + $lum.Value / 100 }
  $m[18] = 1; $m[24] = 1
  [Win]::MagSetFullscreenColorEffect($m) | Out-Null
}
function Preset($a, $b, $c, $d, $e, $f) { $sat.Value=$a; $con.Value=$b; $lum.Value=$c; $rou.Value=$d; $ver.Value=$e; $ble.Value=$f }

$o = [Windows.Markup.XamlReader]::Parse('<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" WindowStyle="None" AllowsTransparency="True" Background="Transparent" Topmost="True" ShowInTaskbar="False" ShowActivated="False" Width="100" Height="100"><Path/></Window>')
$o.Left = ([Windows.SystemParameters]::PrimaryScreenWidth - 100) / 2
$o.Top = ([Windows.SystemParameters]::PrimaryScreenHeight - 100) / 2
$vis = @{forme=0; coul='#00FF00'}
function Couleur($hex) { [Windows.Media.ColorConverter]::ConvertFromString($hex) }
function Brosse($hex) { (New-Object Windows.Media.BrushConverter).ConvertFromString($hex) }
function Cer($r, $x = 0, $y = 0) { "M $($x-$r),$y A $r,$r 0 1 1 $($x+$r),$y A $r,$r 0 1 1 $($x-$r),$y Z" }
$croix = 'M -10,0 H 10 M 0,-10 V 10'
$trou = 'M -10,0 H -3 M 3,0 H 10 M 0,-10 V -3 M 0,3 V 10'
$carre = 'M -8,-8 H 8 V 8 H -8 Z'
$losange = 'M 0,-10 L 10,0 L 0,10 L -10,0 Z'
$coins = 'M -9,-4 V -9 H -4 M 4,-9 H 9 V -4 M 9,4 V 9 H 4 M -4,9 H -9 V 4'
# chaque viseur : (traits, parties pleines)
$formes = @(
  @($croix, ''), @($trou, ''), @('M -5,0 H 5 M 0,-5 V 5', ''), @($trou, (Cer 1.5)),
  @('', (Cer 2)), @('', (Cer 3.5)), @((Cer 8), (Cer 1.5)), @('M -10,0 H -3 M 3,0 H 10 M 0,3 V 10', (Cer 1.5)),
  @('M -8,8 L 0,0 L 8,8', ''), @($coins, (Cer 1.5)), @("$(Cer 6) M -10,0 H -6 M 6,0 H 10 M 0,-10 V -6 M 0,6 V 10", (Cer 1.2)),
  @('M -5,-8 A 10,10 0 0 0 -5,8 M 5,-8 A 10,10 0 0 1 5,8', (Cer 1.5)),
  @('M -10,0 H -5 M 5,0 H 10 M 0,-10 V -5 M 0,5 V 10', ''),
  @('M -6,0 H -2 M 2,0 H 6 M 0,-6 V -2 M 0,2 V 6', ''),
  @('M -4,0 H -2 M 2,0 H 4 M 0,-4 V -2 M 0,2 V 4', ''),
  @('M -7,0 H 7 M 0,-7 V 7', ''),
  @('M -6,0 H -2 M 2,0 H 6 M 0,-6 V -2 M 0,2 V 6', (Cer 1.2)),
  @('M -10,0 H -5 M 5,0 H 10 M 0,-10 V -5 M 0,5 V 10', (Cer 1.5)),
  @('M -7,0 H 7 M 0,-7 V 7', (Cer 1.2)),
  @('M -10,0 H -3 M 3,0 H 10 M 0,3 V 10', ''),
  @((Cer 5), ''),
  @((Cer 4), (Cer 1)),
  @('', (Cer 1.2)),
  @('', (Cer 2.8))
)
function Calque($num, $echelle, $centre, $brosse, $trait) {
  $toile = New-Object Windows.Controls.Canvas
  $toile.Width = 100
  $toile.Height = 100
  $toile.Background = [Windows.Media.Brushes]::Transparent
  $toile.ClipToBounds = $true
  foreach ($k in 0, 1) {
    if (-not $formes[$num][$k]) { continue }
    $g = [Windows.Media.Geometry]::Parse($formes[$num][$k]).Clone()
    $tr = New-Object Windows.Media.TransformGroup
    $tr.Children.Add((New-Object Windows.Media.ScaleTransform($echelle, $echelle)))
    $tr.Children.Add((New-Object Windows.Media.TranslateTransform($centre, $centre)))
    $g.Transform = $tr
    foreach ($passe in 'bord', 'couleur') {
      $trace = New-Object Windows.Shapes.Path
      $trace.Data = $g
      $pinceauT = if ($passe -eq 'bord') { [Windows.Media.Brushes]::Black } else { $brosse }
      $trace.Stroke = $pinceauT
      $trace.StrokeThickness = if ($passe -eq 'bord') { $trait + 2 } else { $trait }
      if ($k -eq 1) { $trace.Fill = $pinceauT }
      $trace.Tag = if ($passe -eq 'bord') { 'bord' } elseif ($k -eq 1) { 'plein' } else { 'trait' }
      $trace.StrokeStartLineCap = 'Round'; $trace.StrokeEndLineCap = 'Round'; $trace.StrokeLineJoin = 'Round'
      [void]$toile.Children.Add($trace)
    }
  }
  $toile
}
$tuiles = foreach ($i in 0..($formes.Count - 1)) {
  $tuile = New-Object Windows.Controls.Border
  $tuile.Width = 72; $tuile.Height = 72; $tuile.Margin = '0,0,8,8'; $tuile.CornerRadius = '36'
  $tuile.BorderThickness = '3'; $tuile.Cursor = 'Hand'; $tuile.Tag = $i
  $tuile.Background = Brosse '#DD0F2A1C'
  $tuile.Child = Calque $i 2.4 33 (Brosse '#FFFFFF') 2.2
  $tuile.Child.Width = 66; $tuile.Child.Height = 66
  $tuile.add_MouseEnter({ $this.Background = Brosse '#EE8E1B30' })
  $tuile.add_MouseLeave({ $this.Background = Brosse '#DD0F2A1C' })
  $tuile.add_MouseLeftButtonDown({ $vis.forme = $this.Tag; $voir.IsChecked = $true; $panneau.Visibility = 'Visible'; Dessiner })
  $galerie.Children.Add($tuile) | Out-Null
  $tuile
}
function Dessiner {
  $pinceau = Brosse $vis.coul
  $o.Content = Calque $vis.forme ($taille.Value / 20) 50 $pinceau $ep.Value
  $apercu.Content = Calque $vis.forme ($taille.Value / 20) 50 $pinceau $ep.Value
  foreach ($t in $tuiles) {
    $choisi = $t.Tag -eq $vis.forme
    $t.BorderBrush = if ($choisi) { Brosse '#FFD45C' } else { Brosse '#55E8C66A' }
    foreach ($trace in $t.Child.Children) { if ($trace.Tag -ne 'bord') { $c = if ($choisi) { $pinceau } else { Brosse '#FFFFFF' }; $trace.Stroke = $c; if ($trace.Tag -eq 'plein') { $trace.Fill = $c } } }
  }
}
function TsvVersHex($h, $s, $v) {
  $c = $v * $s; $hp = ($h % 360) / 60; $x = $c * (1 - [Math]::Abs(($hp % 2) - 1)); $m = $v - $c
  switch ([int][Math]::Floor($hp)) {
    0 { $r=$c; $g=$x; $b=0 } 1 { $r=$x; $g=$c; $b=0 } 2 { $r=0; $g=$c; $b=$x }
    3 { $r=0; $g=$x; $b=$c } 4 { $r=$x; $g=0; $b=$c } default { $r=$c; $g=0; $b=$x }
  }
  '#{0:X2}{1:X2}{2:X2}' -f [int](255*($r+$m)), [int](255*($g+$m)), [int](255*($b+$m))
}
function PlacerRepere {
  $fondTeinte.Fill = Brosse (TsvVersHex $vis.h 1 1)
  [Windows.Controls.Canvas]::SetLeft($repere, $vis.s * 340 - 7)
  [Windows.Controls.Canvas]::SetTop($repere, (1 - $vis.v) * 140 - 7)
}
function Choisir($hex) {
  $c = Couleur $hex
  $r = $c.R / 255; $g = $c.G / 255; $b = $c.B / 255
  $max = [Math]::Max($r, [Math]::Max($g, $b)); $d = $max - [Math]::Min($r, [Math]::Min($g, $b))
  $h = 0
  if ($d -gt 0) {
    if ($max -eq $r) { $h = 60 * ((($g - $b) / $d) % 6) }
    elseif ($max -eq $g) { $h = 60 * (($b - $r) / $d + 2) }
    else { $h = 60 * (($r - $g) / $d + 4) }
  }
  if ($h -lt 0) { $h += 360 }
  $vis.maj = $true
  $vis.h = $h; $vis.s = if ($max) { $d / $max } else { 0 }; $vis.v = $max
  $vis.coul = '#{0:X2}{1:X2}{2:X2}' -f $c.R, $c.G, $c.B
  $teinte.Value = $h; $hexa.Text = $vis.coul; $vis.maj = $false
  PlacerRepere; Dessiner
}
function AppliquerTsv {
  $vis.coul = TsvVersHex $vis.h $vis.s $vis.v
  $hexa.Text = $vis.coul; PlacerRepere; Dessiner
}
function Pointer($ev) {
  $p = $ev.GetPosition($nuancier)
  $vis.s = [Math]::Max(0, [Math]::Min(1, $p.X / 340))
  $vis.v = 1 - [Math]::Max(0, [Math]::Min(1, $p.Y / 140))
  AppliquerTsv
}
$nuancier.add_MouseLeftButtonDown({ $nuancier.CaptureMouse() | Out-Null; Pointer $_ })
$nuancier.add_MouseMove({ if ($nuancier.IsMouseCaptured) { Pointer $_ } })
$nuancier.add_MouseLeftButtonUp({ $nuancier.ReleaseMouseCapture() })
$teinte.add_ValueChanged({ if (-not $vis.maj) { $vis.h = $teinte.Value; AppliquerTsv } })
function LireHexa {
  $t = $hexa.Text.Trim().TrimStart('#')
  if ($t -match '^[0-9a-fA-F]{6}$') { Choisir "#$t" } else { $hexa.Text = $vis.coul }
}
$hexa.add_KeyDown({ if ($_.Key -eq 'Return') { LireHexa } })
$hexa.add_LostFocus({ LireHexa })
$fermerPanneau.add_Click({ $panneau.Visibility = 'Collapsed' })
$onglets.add_SelectionChanged({ if ($onglets.SelectedItem -ne $tabViseur) { $panneau.Visibility = 'Collapsed' } })
foreach ($hex in '#00FF00','#00FFC8','#00E5FF','#1E90FF','#7B2CFF','#FF3DF2','#FF2D2D','#FF6A00','#FFE600','#FFFFFF','#E8C66A','#000000') {
  $e = New-Object Windows.Shapes.Ellipse
  $e.Width = 23; $e.Height = 23; $e.Margin = '0,0,5,4'; $e.Stroke = Brosse '#88FFFFFF'; $e.Cursor = 'Hand'; $e.Fill = Brosse $hex; $e.Tag = $hex
  $e.add_MouseLeftButtonDown({ Choisir $this.Tag })
  $pastilles.Children.Add($e) | Out-Null
}

$barre.add_MouseLeftButtonDown({ $w.DragMove() })
$mini.add_Click({ $w.WindowState = 'Minimized' })
$fermer.add_Click({ $w.Close() })
$diag.add_Click({ Analyser }); $maxi.add_Click({ BoostMaxi }); $go.add_Click({ Booster }); $appliquer.add_Click({ Booster })
$annuler.add_Click({ Annuler }); $nettoyer.add_Click({ Nettoyer })
$raccourci.add_Click({
  $l = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'BoostPC.lnk'))
  $l.TargetPath = $env:MOI; $l.WindowStyle = 7; $l.Save()
  Dire 'Raccourci créé sur le Bureau.'
})
foreach ($s in $sat, $con, $lum, $rou, $ver, $ble) { $s.add_ValueChanged({ Couleurs }) }
$pNormal.add_Click({ Preset 100 100 0 100 100 100 })
$pVif.add_Click({ Preset 145 108 0 100 100 100 })
$pComp.add_Click({ Preset 130 105 5 100 100 100 })
$pNuit.add_Click({ Preset 90 100 -3 105 92 70 })
$voir.add_Checked({
  $o.Show(); Dessiner
  $h = (New-Object Windows.Interop.WindowInteropHelper($o)).Handle
  [Win]::SetWindowLong($h, -20, ([Win]::GetWindowLong($h, -20) -bor 0x080800A0)) | Out-Null
})
$voir.add_Unchecked({ $o.Hide() })
$taille.add_ValueChanged({ Dessiner }); $ep.add_ValueChanged({ Dessiner })

$ci = New-Object Microsoft.VisualBasic.Devices.ComputerInfo
function Stats {
  if ($partie.nom -or $w.WindowState -eq 'Minimized') { return }
  $pct = [int](100 - 100 * $ci.AvailablePhysicalMemory / $ci.TotalPhysicalMemory)
  $ram.Value = $pct; $ramT.Text = "Mémoire utilisée : $pct %"
}
$disque = New-Object IO.DriveInfo($env:SystemDrive)
$dsk.Value = 100 - 100 * $disque.AvailableFreeSpace / $disque.TotalSize
$dskT.Text = "Disque : {0:N0} Go libres" -f ($disque.AvailableFreeSpace / 1GB)
$cpu.Text = "Processeur : " + (Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0').ProcessorNameString
$gpu.Text = "Carte graphique : " + ((Get-CimInstance Win32_VideoController).Name -join ', ')
Stats
$horloge = New-Object Windows.Threading.DispatcherTimer
$horloge.Interval = [TimeSpan]::FromSeconds(4); $horloge.add_Tick({ Stats }); $horloge.Start()

if (Test-Path $config) {
  $k = Get-Content $config -Raw | ConvertFrom-Json
  Preset $k.sat $k.con $k.lum $k.rou $k.ver $k.ble
  $taille.Value = $k.taille; $ep.Value = $k.ep; $vis.coul = $k.coul
  $vis.forme = [int]($k.forme -as [int])
  if ($vis.forme -ge $formes.Count) { $vis.forme = 0 }
}
Choisir $vis.coul
$w.add_ContentRendered({ [Win]::ShowWindow([Win]::GetConsoleWindow(), 0) | Out-Null })
$w.add_Closing({
  @{sat=$sat.Value; con=$con.Value; lum=$lum.Value; rou=$rou.Value; ver=$ver.Value; ble=$ble.Value
    taille=$taille.Value; ep=$ep.Value; coul=$vis.coul; forme=$vis.forme} | ConvertTo-Json | Set-Content $config
  $horloge.Stop(); $o.Close()
})

function Temps($sec) { [Windows.Duration]::new([TimeSpan]::FromSeconds($sec)) }
function Boucle($de, $vers, $sec) {
  $an = New-Object Windows.Media.Animation.DoubleAnimation($de, $vers, (Temps $sec))
  $an.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever
  $an
}
$ciel = New-Object Windows.Media.LinearGradientBrush
$ciel.StartPoint = '0,0'; $ciel.EndPoint = '1,1'
foreach ($t in @('#35101B','#641629',0), @('#10251B','#285A37',0.55), @('#260D17','#681D2A',1)) {
  $st = New-Object Windows.Media.GradientStop(([Windows.Media.ColorConverter]::ConvertFromString($t[0])), $t[2])
  $an = New-Object Windows.Media.Animation.ColorAnimation
  $an.To = [Windows.Media.ColorConverter]::ConvertFromString($t[1]); $an.Duration = Temps 7
  $an.AutoReverse = $true; $an.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever
  $ciel.GradientStops.Add($st)
}
$racine.Background = $ciel

function Neige { return;
  $neige.Children.Clear()
  $large = $neige.ActualWidth; $haut = $neige.ActualHeight
  for ($i = 0; $i -lt 24; $i++) {
    $fl = New-Object Windows.Controls.TextBlock
    $fl.Text = if ($i % 3) { '•' } else { '❄' }
    $fl.FontSize = Get-Random -Minimum 10 -Maximum 24
    $fl.Foreground = 'White'; $fl.Opacity = 0.65
    $x = Get-Random -Maximum ([int]$large)
    $duree = Get-Random -Minimum 6.0 -Maximum 14.0
    $chute = Boucle -30 $haut $duree
    $chute.BeginTime = [TimeSpan]::FromSeconds(-(Get-Random -Maximum $duree))
    $vent = Boucle ($x - 25) ($x + 25) (Get-Random -Minimum 2.0 -Maximum 4.0); $vent.AutoReverse = $true
    $fl.BeginAnimation([Windows.Controls.Canvas]::TopProperty, $chute)
    $fl.BeginAnimation([Windows.Controls.Canvas]::LeftProperty, $vent)
    $neige.Children.Add($fl) | Out-Null
  }
  for ($i = 0; $i * 36 -lt $large; $i++) {
    $boule = New-Object Windows.Shapes.Ellipse
    $boule.Width = 8; $boule.Height = 11
    $boule.Fill = Brosse (@('#FF3B3B','#2EE672','#FFD23F','#3FC5FF')[$i % 4])
    [Windows.Controls.Canvas]::SetLeft($boule, $i * 36 + 10)
    $clig = Boucle 1 0.2 0.8; $clig.AutoReverse = $true
    $clig.BeginTime = [TimeSpan]::FromSeconds(($i % 4) * 0.3)
    $boule.BeginAnimation([Windows.UIElement]::OpacityProperty, $clig)
    $neige.Children.Add($boule) | Out-Null
  }
}
$neige.add_SizeChanged({ Neige })

function Flocons {
  foreach ($old in @($neige.Children)) {
    if ($old.Tag -eq 'flocon' -or $old.Tag -eq 'guirlande') { $neige.Children.Remove($old) }
  }
  $large = [Math]::Max(800, $neige.ActualWidth)
  $haut = [Math]::Max(500, $neige.ActualHeight)

  # Guirlande lumineuse de Noël, discrète au-dessus de la fenêtre.
  $fil = New-Object Windows.Shapes.Path
  $fil.Tag = 'guirlande'
  $fil.Data = [Windows.Media.Geometry]::Parse("M 0,48 Q $($large / 2),82 $large,48")
  $fil.Stroke = Brosse '#9975A98A'
  $fil.StrokeThickness = 2
  $neige.Children.Add($fil) | Out-Null
  $teintes = @('#FF4057','#FFD45C','#55E6A5','#75D9FF','#F4F7FF')
  for ($i = 0; $i -lt 19; $i++) {
    $x = 18 + ($large - 36) * $i / 18
    $y = 48 + 34 * [Math]::Sin([Math]::PI * $i / 18)
    $ampoule = New-Object Windows.Shapes.Ellipse
    $ampoule.Tag = 'guirlande'
    $ampoule.Width = 9; $ampoule.Height = 12
    $ampoule.Fill = Brosse $teintes[$i % $teintes.Count]
    [Windows.Controls.Canvas]::SetLeft($ampoule, $x)
    [Windows.Controls.Canvas]::SetTop($ampoule, $y)
    $clignote = Boucle 1 0.28 (Get-Random -Minimum 0.7 -Maximum 1.5)
    $clignote.AutoReverse = $true
    $clignote.BeginTime = [TimeSpan]::FromSeconds($i * 0.09)
    $ampoule.BeginAnimation([Windows.UIElement]::OpacityProperty, $clignote)
    $neige.Children.Add($ampoule) | Out-Null
  }

  # Neige en plusieurs formes, tailles et vitesses, avec halo et rotation.
  $symboles = @('❄','❅','❆','✻','✧','·')
  for ($i = 0; $i -lt 26; $i++) {
    $f = New-Object Windows.Controls.TextBlock
    $f.Tag = 'flocon'
    $f.Text = $symboles[$i % $symboles.Count]
    $f.FontSize = Get-Random -Minimum 11 -Maximum 29
    $f.FontWeight = if ($i % 4 -eq 0) { 'SemiBold' } else { 'Normal' }
    $f.Foreground = Brosse (@('#F8FCFF','#C8F1FF','#FFFFFF','#A9DFFF')[$i % 4])
    $f.Opacity = (Get-Random -Minimum 35 -Maximum 91) / 100.0
    $x = Get-Random -Minimum 0 -Maximum ([int]$large)
    $y = Get-Random -Minimum -900 -Maximum ([int]$haut)
    [Windows.Controls.Canvas]::SetLeft($f, $x)
    [Windows.Controls.Canvas]::SetTop($f, $y)
    $duree = Get-Random -Minimum 8 -Maximum 19
    $fall = [Windows.Media.Animation.DoubleAnimation]::new($y, ($y + $haut + 900), (Temps $duree))
    $fall.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever
    $fall.BeginTime = [TimeSpan]::FromSeconds(-(Get-Random -Minimum 0 -Maximum $duree))
    $f.BeginAnimation([Windows.Controls.Canvas]::TopProperty, $fall)
    $sway = [Windows.Media.Animation.DoubleAnimation]::new($x, ($x + (Get-Random -Minimum -65 -Maximum 66)), (Temps (Get-Random -Minimum 2 -Maximum 5)))
    $sway.AutoReverse = $true
    $sway.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever
    $f.BeginAnimation([Windows.Controls.Canvas]::LeftProperty, $sway)
    $spin = [Windows.Media.Animation.DoubleAnimation]::new(0, 360, (Temps (Get-Random -Minimum 5 -Maximum 12)))
    $spin.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever
    $f.RenderTransformOrigin = '0.5,0.5'
    $f.RenderTransform = [Windows.Media.RotateTransform]::new()
    $f.RenderTransform.BeginAnimation([Windows.Media.RotateTransform]::AngleProperty, $spin)
    $neige.Children.Add($f) | Out-Null
  }
}
$w.add_ContentRendered({ Flocons })


$pulse = Boucle 1 0.7 1.2; $pulse.AutoReverse = $true
$go.BeginAnimation([Windows.UIElement]::OpacityProperty, $pulse)
$onglets.add_SelectionChanged({
  $fondu = New-Object Windows.Media.Animation.DoubleAnimation(0, 1, (Temps 0.4))
  $page = $onglets.SelectedItem.Content
  if ($page) {
    $page.BeginAnimation([Windows.UIElement]::OpacityProperty, $fondu)
    $glisse = [Windows.Media.TranslateTransform]::new(); $page.RenderTransform = $glisse
    $glisse.BeginAnimation([Windows.Media.TranslateTransform]::XProperty, (Vers 28 0 0.32))
  }
})

function Plein { if ($w.WindowState -eq 'Maximized') { $w.WindowState = 'Normal' } else { $w.WindowState = 'Maximized' } }
$plein.add_Click({ Plein })
$w.add_KeyDown({ if ($_.Key -eq 'F11') { Plein } elseif ($_.Key -eq 'Escape') { $w.WindowState = 'Normal' } })

$actions = [ordered]@{
  'Programmes au démarrage' = { Start-Process 'ms-settings:startupapps' }
  'Gestionnaire des tâches' = { Start-Process taskmgr }
  'Carte graphique des jeux' = { Start-Process 'ms-settings:display-advancedgraphics' }
  'Réglages de la souris' = { Start-Process main.cpl }
  'Nettoyage de disque' = { Start-Process cleanmgr }
  'Optimiser les disques' = { Start-Process dfrgui }
  'Stockage' = { Start-Process 'ms-settings:storagesense' }
  'Mises à jour Windows' = { Start-Process 'ms-settings:windowsupdate' }
  'Vider le cache DNS' = { ipconfig /flushdns | Out-Null; $res.Text = if ($LASTEXITCODE -eq 0) { 'Cache DNS vidé.' } else { 'Impossible de vider le cache DNS.' } }
  'Vider la corbeille' = {
    if ([Windows.MessageBox]::Show('Vider la corbeille ? Les fichiers seront supprimés pour de bon.', 'BoostPC', 'YesNo') -eq 'Yes') {
      Clear-RecycleBin -Force -ErrorAction SilentlyContinue; $res.Text = 'Corbeille vidée.'
    }
  }
  'Tester mon ping' = {
    $rep = Test-Connection 1.1.1.1 -Count 4 -ErrorAction SilentlyContinue
    $res.Text = if ($rep) { "Ping moyen : {0:N0} ms" -f ($rep | Measure-Object ResponseTime -Average).Average } else { 'Pas de réponse.' }
  }
  'Qui prend la mémoire ?' = {
    $top = Get-Process | Group-Object ProcessName | ForEach-Object { [pscustomobject]@{n=$_.Name; m=($_.Group | Measure-Object WorkingSet64 -Sum).Sum} } | Sort-Object m -Descending | Select-Object -First 5
    $res.Text = ($top | ForEach-Object { "{0} : {1:N0} Mo" -f $_.n, ($_.m / 1MB) }) -join "`n"
  }
}
foreach ($nom in $actions.Keys) {
  $bt = New-Object Windows.Controls.Button
  $bt.Content = $nom; $bt.Width = 290; $bt.Tag = $actions[$nom]
  $bt.add_Click({ & $this.Tag })
  $outils.Children.Add($bt) | Out-Null
}

function Vers($de, $a, $sec) { $v = [Windows.Media.Animation.DoubleAnimation]::new($de, $a, (Temps $sec)); $v.EasingFunction = [Windows.Media.Animation.CubicEase]::new(); $v }
function Va($de, $a, $sec, $retard) { $v = Boucle $de $a $sec; $v.AutoReverse = $true; $v.BeginTime = [TimeSpan]::FromSeconds($retard); $v }
function Pt($x, $y, $z) { [Windows.Media.Media3D.Point3D]::new($x, $y, $z) }
function Vec($x, $y, $z) { [Windows.Media.Media3D.Vector3D]::new($x, $y, $z) }
function Maille { [Windows.Media.Media3D.MeshGeometry3D]::new() }
function Groupe { [Windows.Media.Media3D.Model3DGroup]::new() }
function Tri($m, $a, $b, $c) { $m.Positions.Add($a); $m.Positions.Add($b); $m.Positions.Add($c) }
function Mat($hex) {
  $g = [Windows.Media.Media3D.MaterialGroup]::new()
  $g.Children.Add([Windows.Media.Media3D.DiffuseMaterial]::new((Brosse $hex)))
  $g.Children.Add([Windows.Media.Media3D.SpecularMaterial]::new((Brosse '#55FFFFFF'), 40))
  $g
}
function Objet($parent, $maille, $mat, $x, $y, $z, $sx, $sy, $sz) {
  $g = [Windows.Media.Media3D.GeometryModel3D]::new($maille, $mat); $g.BackMaterial = $mat
  $tr = [Windows.Media.Media3D.Transform3DGroup]::new()
  $tr.Children.Add([Windows.Media.Media3D.ScaleTransform3D]::new($sx, $sy, $sz))
  $tr.Children.Add([Windows.Media.Media3D.TranslateTransform3D]::new($x, $y, $z))
  $g.Transform = $tr; $parent.Children.Add($g)
}
function Cone($r, $y1, $y2) {
  $m = Maille
  for ($i = 0; $i -lt 18; $i++) {
    $a = $i * [Math]::PI / 9; $b = ($i + 1) * [Math]::PI / 9
    Tri $m (Pt ($r * [Math]::Cos($a)) $y1 ($r * [Math]::Sin($a))) (Pt 0 $y2 0) (Pt ($r * [Math]::Cos($b)) $y1 ($r * [Math]::Sin($b)))
  }
  $m
}
function Rond($i, $j) { $a = $i * [Math]::PI / 6; $b = $j * [Math]::PI / 8; Pt ([Math]::Sin($b) * [Math]::Cos($a)) ([Math]::Cos($b)) ([Math]::Sin($b) * [Math]::Sin($a)) }
$sphere = Maille
for ($i = 0; $i -lt 12; $i++) { for ($j = 0; $j -lt 8; $j++) {
  Tri $sphere (Rond $i $j) (Rond ($i+1) $j) (Rond $i ($j+1))
  Tri $sphere (Rond ($i+1) $j) (Rond ($i+1) ($j+1)) (Rond $i ($j+1))
} }
foreach ($q in $sphere.Positions) { $sphere.Normals.Add((Vec $q.X $q.Y $q.Z)) }
$cube = Maille
$coins = foreach ($i in 0..7) { Pt (($i -band 1) - 0.5) ((($i -shr 1) -band 1) - 0.5) ((($i -shr 2) -band 1) - 0.5) }
foreach ($face in '0132','4576','0451','2673','0264','1375') {
  $q = foreach ($k in 0..3) { $coins[[int]$face[$k] - 48] }
  Tri $cube $q[0] $q[1] $q[2]; Tri $cube $q[0] $q[2] $q[3]
}

$cam = [Windows.Media.Media3D.PerspectiveCamera]::new((Pt 0 3.1 10.5), (Vec 0 -0.05 -1), (Vec 0 1 0), 32)
$scene.Camera = $cam
$intro = [Windows.Media.Animation.Point3DAnimation]::new((Pt 0 7 28), (Pt 0 3.1 10.5), (Temps 2.5))
$intro.EasingFunction = [Windows.Media.Animation.CubicEase]::new()
$cam.BeginAnimation([Windows.Media.Media3D.PerspectiveCamera]::PositionProperty, $intro)
$monde = Groupe; $arbre = Groupe
$monde.Children.Add([Windows.Media.Media3D.AmbientLight]::new((Couleur '#879BB8')))
$monde.Children.Add([Windows.Media.Media3D.DirectionalLight]::new((Couleur '#FFF4D6'), (Vec -1 -1 -1)))
$monde.Children.Add([Windows.Media.Media3D.PointLight]::new((Couleur '#6FCBFF'), (Pt 3 2 4)))
$monde.Children.Add([Windows.Media.Media3D.PointLight]::new((Couleur '#FFD45C'), (Pt -3 3 2)))
Objet $arbre (Cone 0.3 0 4.3) (Mat '#4A2A12') 0 0 0 1 1 1
Objet $monde (Cone 3.1 -0.25 0.1) (Mat '#DCEBFF') 0 0 0 1 1 1
$alea = [Random]::new(7); $verts = foreach ($i in 0..3) { Maille }; $givre = Maille
$bouts = New-Object System.Collections.ArrayList
foreach ($n in 0..40) {
  $u = $n / 40; $y0 = 0.6 + 3.8 * $u; $long = 1.95 * (1 - $u) + 0.25; $nb = [int](13 - 7 * $u)
  foreach ($b in 0..($nb - 1)) {
    $a = 6.2832 * $b / $nb + $n * 0.7 + 0.35 * $alea.NextDouble(); $l = $long * (0.8 + 0.35 * $alea.NextDouble())
    $cx = [Math]::Cos($a); $cz = [Math]::Sin($a); $m = $verts[$alea.Next(4)]; $pas = $l / 8
    foreach ($k in 0..7) {
      $f = $k / 8; $r = $l * $f; $r2 = $r + $pas * 1.7
      $y = $y0 - 0.45 * $l * $f + 0.25 * $l * $f * $f; $larg = 0.26 * $l * (1.1 - $f) + 0.05
      $p1 = Pt ($r * $cx) $y ($r * $cz); $p3 = Pt ($r2 * $cx) ($y - 0.03) ($r2 * $cz)
      foreach ($c in -1, 1) { Tri $m $p1 (Pt (($r + $pas) * $cx - $c * $larg * $cz) ($y - 0.08) (($r + $pas) * $cz + $c * $larg * $cx)) $p3 }
      Tri $m $p1 (Pt (($r + $pas) * $cx) ($y + 0.11) (($r + $pas) * $cz)) $p3
      foreach ($c in -1, 1) { $e = $c * ($larg + 0.08); Tri $m $p1 (Pt (($r + 0.12) * $cx - $e * $cz) ($y - 0.14 + 0.1 * $alea.NextDouble()) (($r + 0.12) * $cz + $e * $cx)) (Pt (($r + 0.05) * $cx) ($y + 0.02) (($r + 0.05) * $cz)) }
    }
    Tri $givre (Pt (0.7 * $l * $cx) ($y + 0.1) (0.7 * $l * $cz)) (Pt ($l * $cx - 0.07 * $cz) ($y + 0.03) ($l * $cz + 0.07 * $cx)) (Pt ($l * $cx + 0.07 * $cz) ($y + 0.03) ($l * $cz - 0.07 * $cx))
    if ($b % 3 -eq 0) { [void]$bouts.Add(@(($l * $cx), $y, ($l * $cz))) }
  }
}
$teintesSapin = '#12301F','#1C4429','#285A37','#0E2618'
foreach ($i in 0..3) { Objet $arbre $verts[$i] (Mat $teintesSapin[$i]) 0 0 0 1 1 1 }
Objet $arbre $givre (Mat '#EAF6FF') 0 0 0 1 1 1
$ruban = Maille
foreach ($i in 0..239) {
  $q = foreach ($j in $i, ($i + 1)) { $u = $j / 240; $r = 1.7 * (1 - $u) + 0.22; $y = 0.55 + 3.7 * $u + 0.07 * [Math]::Sin($j * 0.5); $x = $r * [Math]::Cos($j * 0.13); $z = $r * [Math]::Sin($j * 0.13); Pt $x $y $z; Pt $x ($y + 0.06) $z }
  Tri $ruban $q[0] $q[1] $q[2]; Tri $ruban $q[1] $q[3] $q[2]
}
$dore = Mat '#FFD45C'; $dore.Children.Add([Windows.Media.Media3D.EmissiveMaterial]::new((Brosse '#66E8A020')))
Objet $arbre $ruban $dore 0 0 0 1 1 1
$lueurs = foreach ($i in 0..2) {
  $br = [Windows.Media.SolidColorBrush]::new((Couleur (@('#FFE7A0','#FF3550','#6FD8FF')[$i])))
  $br.BeginAnimation([Windows.Media.Brush]::OpacityProperty, (Va 1 0.15 0.6 ($i * 0.4)))
  [Windows.Media.Media3D.EmissiveMaterial]::new($br)
}
$boules = foreach ($h in '#D1121F','#E8B93E','#1F6FEB','#E9EEF5') { Mat $h }
$i = 0
foreach ($p in $bouts) {
  if ($i % 3 -eq 0) { Objet $arbre $sphere $boules[($i / 3) % 4] $p[0] ($p[1] - 0.13) $p[2] 0.11 0.11 0.11 }
  else { Objet $arbre $sphere $lueurs[$i % 3] $p[0] ($p[1] + 0.03) $p[2] 0.04 0.04 0.04 }
  $i++
}
$retard = 0
foreach ($q in @(1.7,0.9,0.65,'#E5383B'), @(-1.8,0.7,0.8,'#2D7DFF'), @(0.3,2.1,0.55,'#9B4DFF'), @(-0.8,-1.9,0.7,'#E5383B')) {
  $cad = Groupe; $t = $q[2]; $y = $t / 2 - 0.2; $or = Mat '#E8C66A'
  Objet $cad $cube (Mat $q[3]) $q[0] $y $q[1] $t $t $t
  Objet $cad $cube $or $q[0] $y $q[1] ($t * 1.04) ($t * 1.04) ($t * 0.18)
  Objet $cad $cube $or $q[0] $y $q[1] ($t * 0.18) ($t * 1.04) ($t * 1.04)
  $saut = [Windows.Media.Media3D.TranslateTransform3D]::new(); $cad.Transform = $saut
  $saut.BeginAnimation([Windows.Media.Media3D.TranslateTransform3D]::OffsetYProperty, (Va 0 0.3 0.5 $retard))
  $retard += 0.35; $arbre.Children.Add($cad)
}
function Pointe($i) { $r = if ($i % 2) { 0.2 } else { 0.5 }; $a = [Math]::PI / 2 + $i * [Math]::PI / 5; Pt ($r * [Math]::Cos($a)) ($r * [Math]::Sin($a)) 0 }
$astre = Maille
for ($i = 0; $i -lt 10; $i++) { Tri $astre (Pt 0 0 0.16) (Pointe $i) (Pointe ($i+1)); Tri $astre (Pt 0 0 -0.16) (Pointe ($i+1)) (Pointe $i) }
$orVif = Mat '#E8C66A'; $orVif.Children.Add([Windows.Media.Media3D.EmissiveMaterial]::new((Brosse '#88E8C66A')))
$etoile = Groupe; Objet $etoile $astre $orVif 0 4.7 0 1 1 1
function Tourner($groupe, $sec) {
  $axe = [Windows.Media.Media3D.AxisAngleRotation3D]::new((Vec 0 1 0), 0)
  $groupe.Transform = [Windows.Media.Media3D.RotateTransform3D]::new($axe)
  $axe.BeginAnimation([Windows.Media.Media3D.AxisAngleRotation3D]::AngleProperty, (Boucle 0 360 $sec))
}
Tourner $arbre 16; Tourner $etoile 4
$monde.Children.Add($arbre); $monde.Children.Add($etoile)

# Floating ice crystals around the tree, with soft blue/silver highlights.
$glaces = Groupe
$cristal = Maille
Tri $cristal (Pt 0 0.22 0) (Pt -0.13 0 0) (Pt 0 0 0.13)
Tri $cristal (Pt 0 0.22 0) (Pt 0.13 0 0) (Pt 0 0 0.13)
Tri $cristal (Pt 0 0.22 0) (Pt 0.13 0 0) (Pt 0 0 -0.13)
Tri $cristal (Pt 0 0.22 0) (Pt -0.13 0 0) (Pt 0 0 -0.13)
$glaceMat = Mat '#BFEAFF'
$glaceMat.Children.Add([Windows.Media.Media3D.EmissiveMaterial]::new((Brosse '#557BCFFF')))
foreach ($i in 0..9) {
  $a = $i * [Math]::PI * 2 / 10
  $xx = 2.45 * [Math]::Cos($a)
  $zz = 1.0 * [Math]::Sin($a)
  Objet $glaces $cristal $glaceMat $xx (0.5 + 0.42 * [Math]::Sin($i * 1.7)) $zz 0.8 0.8 0.8
}
Tourner $glaces 24
$visuel = [Windows.Media.Media3D.ModelVisual3D]::new(); $visuel.Content = $monde
$nlMonde = & {
function Surface($nu, $nv, $f) {
  $m = [Windows.Media.Media3D.MeshGeometry3D]::new()
  for ($i = 0; $i -le $nu; $i++) { for ($j = 0; $j -le $nv; $j++) { $p = & $f (2 * [Math]::PI * $i / $nu) ($j / $nv); $m.Positions.Add((Pt $p[0] $p[1] $p[2])) } }
  for ($i = 0; $i -lt $nu; $i++) { for ($j = 0; $j -lt $nv; $j++) { $k = $i * ($nv + 1) + $j
    foreach ($q in $k, ($k + $nv + 1), ($k + 1), ($k + 1), ($k + $nv + 1), ($k + $nv + 2)) { $m.TriangleIndices.Add($q) } } }
  $m
}
function Anneau($rayon, $tube) { Surface 72 10 { param($u, $v) $a = -2 * [Math]::PI * $v; $d = $rayon + $tube * [Math]::Cos($a); ($d * [Math]::Cos($u)), ($tube * [Math]::Sin($a)), ($d * [Math]::Sin($u)) } }
function Brillant($hex, $lueur) { $mm = Mat $hex; $mm.Children.Add([Windows.Media.Media3D.EmissiveMaterial]::new((Brosse $lueur))); $mm }
function Anime($cible, $prop, $de, $a, $sec, $retour) {
  $an = [Windows.Media.Animation.DoubleAnimation]::new($de, $a, [Windows.Duration]::new([TimeSpan]::FromSeconds($sec)))
  $an.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever
  if ($retour) { $an.AutoReverse = $true; $an.EasingFunction = [Windows.Media.Animation.SineEase]::new(); $an.EasingFunction.EasingMode = 'EaseInOut' }
  $cible.BeginAnimation($prop, $an)
}
function Pivot($objet, $ax, $ay, $az, $sec) {
  $rot = [Windows.Media.Media3D.AxisAngleRotation3D]::new((Vec $ax $ay $az), 0)
  Anime $rot ([Windows.Media.Media3D.AxisAngleRotation3D]::AngleProperty) 0 360 $sec $false
  $objet.Transform = [Windows.Media.Media3D.RotateTransform3D]::new($rot, (Pt 0 2.6 0))
}
$nlMonde = [Windows.Media.Media3D.Model3DGroup]::new()
$nlMonde.Children.Add([Windows.Media.Media3D.AmbientLight]::new((Couleur '#6A5A60')))
$nlMonde.Children.Add([Windows.Media.Media3D.DirectionalLight]::new((Couleur '#FFF1DC'), (Vec -1 -1 -1)))
$nlMonde.Children.Add([Windows.Media.Media3D.PointLight]::new((Couleur '#FFB347'), (Pt 3 4 3)))
$nlMonde.Children.Add([Windows.Media.Media3D.PointLight]::new((Couleur '#2FAE66'), (Pt -4 1 2)))
$nlOr = Brillant '#E8C66A' '#40705010'
$nlBoule = [Windows.Media.Media3D.Model3DGroup]::new()
$nlSphere = Surface 56 36 { param($u, $v) $a = [Math]::PI * $v; ([Math]::Sin($a) * [Math]::Cos($u)), ([Math]::Cos($a)), ([Math]::Sin($a) * [Math]::Sin($u)) }
Objet $nlBoule $nlSphere (Brillant '#C4162E' '#30400008') 0 2.6 0 1.35 1.35 1.35
foreach ($h in -0.45, 0, 0.45) { $l = [Math]::Sqrt(1.35 * 1.35 - $h * $h) + 0.01; Objet $nlBoule (Anneau $l 0.035) $nlOr 0 (2.6 + $h) 0 1 1 1 }
Objet $nlBoule $cube $nlOr 0 4.02 0 0.5 0.26 0.5
Objet $nlBoule (Anneau 0.17 0.04) $nlOr 0 4.3 0 1 1 1
foreach ($n in 0..23) { $a = $n * [Math]::PI / 12; Objet $nlBoule $sphere (Brillant '#FFF4C2' '#FFFFD870') (1.34 * [Math]::Cos($a)) (2.6 + 0.22 * [Math]::Sin(4 * $a)) (1.34 * [Math]::Sin($a)) 0.055 0.055 0.055 }
Pivot $nlBoule 0 1 0 18
$nlMonde.Children.Add($nlBoule)
foreach ($def in @(@(2.0, '#E8C66A', 1, 0, 0.35, 9), @(2.35, '#2FAE66', 0.3, 0.2, 1, 13))) {
  $g = [Windows.Media.Media3D.Model3DGroup]::new()
  Objet $g (Anneau $def[0] 0.03) (Brillant $def[1] '#30303010') 0 2.6 0 1 1 1
  Pivot $g $def[2] $def[3] $def[4] $def[5]; $nlMonde.Children.Add($g)
}
$nlCadeaux = [Windows.Media.Media3D.Model3DGroup]::new()
foreach ($n in 0..5) {
  $a = $n * [Math]::PI / 3; $x = 2.35 * [Math]::Cos($a); $z = 2.35 * [Math]::Sin($a); $y = 0.35 + 0.18 * ($n % 2)
  Objet $nlCadeaux $cube (Mat (@('#C4162E', '#1E7A46')[$n % 2])) $x $y $z 0.42 0.42 0.42
  Objet $nlCadeaux $cube $nlOr $x $y $z 0.44 0.44 0.09
  Objet $nlCadeaux $cube $nlOr $x $y $z 0.09 0.44 0.44
}
Pivot $nlCadeaux 0 1 0 14
$nlMonde.Children.Add($nlCadeaux)
$nlFlocons = [Windows.Media.Media3D.MeshGeometry3D]::new()
$hasard = [Random]::new(7)
foreach ($n in 0..139) {
  $x = $hasard.NextDouble() * 8 - 4; $y = $hasard.NextDouble() * 8 - 1; $z = $hasard.NextDouble() * 5 - 3; $t = 0.012 + $hasard.NextDouble() * 0.022
  $base = $nlFlocons.Positions.Count
  foreach ($p in @(@(1,0,0), @(-1,0,0), @(0,1,0), @(0,-1,0), @(0,0,1), @(0,0,-1))) { $nlFlocons.Positions.Add((Pt ($x + $t * $p[0]) ($y + $t * $p[1]) ($z + $t * $p[2]))) }
  foreach ($q in 0,2,4,2,1,4,1,3,4,3,0,4,2,0,5,1,2,5,3,1,5,0,3,5) { $nlFlocons.TriangleIndices.Add($base + $q) }
}
$nlNeige = [Windows.Media.Media3D.Model3DGroup]::new()
foreach ($h in 0, 8) { Objet $nlNeige $nlFlocons (Brillant '#FFFFFF' '#FFBFD8FF') 0 $h 0 1 1 1 }
$nlChute = [Windows.Media.Media3D.TranslateTransform3D]::new(); $nlNeige.Transform = $nlChute
Anime $nlChute ([Windows.Media.Media3D.TranslateTransform3D]::OffsetYProperty) 0 -8 14 $false
$nlMonde.Children.Add($nlNeige)
$nlMonde
}
$visuel.Content = $monde; $scene.Children.Add($visuel)
$oct = New-Object Windows.Media.Media3D.MeshGeometry3D
$oct.Positions = [Windows.Media.Media3D.Point3DCollection]::Parse('1,0,0 -1,0,0 0,1,0 0,-1,0 0,0,1 0,0,-1')
$oct.TriangleIndices = [Windows.Media.Int32Collection]::Parse('0,2,4 2,1,4 1,3,4 3,0,4 2,0,5 1,2,5 3,1,5 0,3,5')
$halo = New-Object Windows.Media.Media3D.Model3DGroup
foreach ($n in 0..47) {
  $ha = $n * [Math]::PI / 24
  $hg = [Windows.Media.Media3D.GeometryModel3D]::new($oct, (Mat (@('#7CF6FF','#B57CFF')[$n % 2])))
  $ht = New-Object Windows.Media.Media3D.Transform3DGroup
  $ht.Children.Add([Windows.Media.Media3D.ScaleTransform3D]::new(0.07, 0.07, 0.07))
  $ht.Children.Add([Windows.Media.Media3D.TranslateTransform3D]::new(3.3 * [Math]::Cos($ha), 2.4 + 0.5 * [Math]::Sin($ha * 3), 3.3 * [Math]::Sin($ha)))
  $hg.Transform = $ht; $halo.Children.Add($hg)
}
$axeHalo = [Windows.Media.Media3D.AxisAngleRotation3D]::new([Windows.Media.Media3D.Vector3D]::new(0,1,0), 0)
$halo.Transform = [Windows.Media.Media3D.RotateTransform3D]::new($axeHalo)
$tourAn = [Windows.Media.Animation.DoubleAnimation]::new(0, 360, [Windows.Duration]::new([TimeSpan]::FromSeconds(12))); $tourAn.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever
$axeHalo.BeginAnimation([Windows.Media.Media3D.AxisAngleRotation3D]::AngleProperty, $tourAn)
$v2 = [Windows.Media.Media3D.ModelVisual3D]::new(); $v2.Content = $halo; 

$halo = [Windows.Media.Effects.DropShadowEffect]::new(); $halo.ShadowDepth = 0; $halo.Color = Couleur '#E8C66A'
$logo.Effect = $halo
$logo.Foreground = Brosse '#FFF4D6'
$logo.FontSize = 25

$eclats = [System.Collections.ArrayList]::new()
function Fete {
  foreach ($vieux in $eclats) { $neige.Children.Remove($vieux) }; $eclats.Clear()
  $cx = $neige.ActualWidth / 2; $cy = $neige.ActualHeight / 2
  for ($i = 0; $i -lt 36; $i++) {
    $et = New-Object Windows.Controls.TextBlock
    $et.Text = @('✦','❄','✧')[$i % 3]; $et.FontSize = Get-Random -Minimum 12 -Maximum 29
    $et.Foreground = Brosse (@('#F8FCFF','#BFEAFF','#E8C66A','#E9F2FF')[$i % 4])
    $a = Get-Random -Maximum 6.28; $d = Get-Random -Minimum 120 -Maximum 520
    $et.BeginAnimation([Windows.Controls.Canvas]::LeftProperty, (Vers $cx ($cx + $d * [Math]::Cos($a)) 1.6))
    $et.BeginAnimation([Windows.Controls.Canvas]::TopProperty, (Vers $cy ($cy + $d * [Math]::Sin($a)) 1.6))
    $et.BeginAnimation([Windows.UIElement]::OpacityProperty, [Windows.Media.Animation.DoubleAnimation]::new(1, 0, (Temps 1.8)))
    $neige.Children.Add($et) | Out-Null; $eclats.Add($et) | Out-Null
  }
}
$go.add_Click({ Fete }); $appliquer.add_Click({ Fete })

function PingMoyen {
  $rep = Test-Connection 1.1.1.1 -Count 4 -ErrorAction SilentlyContinue
  if ($rep) { "{0:N0} ms" -f ($rep | Measure-Object ResponseTime -Average).Average } else { 'pas de réponse' }
}
function Clic($x) { $x.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent)) }
$zero.add_Click({
  $o1.IsChecked = $true; $bSouris.IsChecked = $true; $bHz.IsChecked = $true
  $avantIni = $bIni.IsChecked; $bIni.IsChecked = $false; Booster; $bIni.IsChecked = $avantIni
  ipconfig /flushdns | Out-Null
  Stop-Process -Name OneDrive -ErrorAction SilentlyContinue
  Clic $carte
  $onglets.SelectedIndex = 3; $pingTest.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent)); Fete })
$zeroOff.add_Click({ Annuler; $zeroRes.Text = 'Mode désactivé.' })
$ecranHz.add_Click({ Start-Process 'ms-settings:display-advanced' })
$partage.add_Click({ Start-Process 'ms-settings:delivery-optimization' })

# Ping asynchrone piloté par un minuteur : tout reste sur le thread de l'interface.
$mesure = @{ping=$null; tache=$null; cible=''; envois=0; perdus=0; temps=$null}
$minuteur = New-Object Windows.Threading.DispatcherTimer
$minuteur.Interval = [TimeSpan]::FromMilliseconds(100)
function FinMesure($texte) {
  $minuteur.Stop(); $mesure.tache = $null; $mesure.ping.Dispose()
  $pingTest.IsEnabled = $true; $pingResult.Text = $texte
}
$minuteur.add_Tick({
  try {
    $t = $mesure.tache
    if ($t) {
      if (-not $t.IsCompleted) { return }
      if ($t.Status -eq 'RanToCompletion' -and $t.Result.Status -eq 'Success') { $mesure.temps.Add([double]$t.Result.RoundtripTime) } else { $mesure.perdus++ }
      $mesure.tache = $null
    }
    if ($mesure.envois -lt 30) {
      $mesure.envois++
      $pingResult.Text = "Test en cours vers $($mesure.cible) : $($mesure.envois)/30..."
      $mesure.tache = $mesure.ping.SendPingAsync($mesure.cible, 1000)
      return
    }
    $temps = $mesure.temps
    if ($temps.Count -eq 0) { FinMesure "Aucune réponse de $($mesure.cible). Vérifie l'adresse (le ping peut aussi être bloqué)."; return }
    $stats = $temps | Measure-Object -Average -Minimum -Maximum
    $jitter = 0.0
    for ($j = 1; $j -lt $temps.Count; $j++) { $jitter += [Math]::Abs($temps[$j] - $temps[$j-1]) }
    if ($temps.Count -gt 1) { $jitter /= ($temps.Count - 1) }
    FinMesure ("Cible : {0}`nPaquets : {1}/30 reçus · pertes {2:N1}%`nMoyenne : {3:N1} ms · min {4:N0} ms · max {5:N0} ms`nJitter : {6:N1} ms`nCe n'est pas le ping du serveur de ton jeu." -f $mesure.cible, $temps.Count, (100 * $mesure.perdus / 30), $stats.Average, $stats.Minimum, $stats.Maximum, $jitter)
  } catch { FinMesure "Erreur de mesure : $($_.Exception.Message)" }
})
$pingTest.add_Click({
  $cible = $pingHost.Text.Trim()
  if (-not $cible) { $pingResult.Text = 'Entre une adresse IP ou un nom DNS.'; return }
  $pingTest.IsEnabled = $false
  $mesure.cible = $cible; $mesure.envois = 0; $mesure.perdus = 0; $mesure.tache = $null
  $mesure.temps = New-Object 'System.Collections.Generic.List[double]'
  $mesure.ping = New-Object System.Net.NetworkInformation.Ping
  $minuteur.Start()
})
$suivi = New-Object Windows.Threading.DispatcherTimer
$suivi.Interval = [TimeSpan]::FromMilliseconds(200)
$essais = New-Object System.Collections.ArrayList
$suivi.add_Tick({
  if ($essais | Where-Object { -not $_.t.IsCompleted }) { return }
  $suivi.Stop(); $regions.IsEnabled = $true
  $lignes = foreach ($gr in $essais | Group-Object { $_.nom }) {
    $ok = @($gr.Group | Where-Object { $_.t.Status -eq 'RanToCompletion' -and $_.t.Result.Status -eq 'Success' } | ForEach-Object { $_.t.Result.RoundtripTime })
    if ($ok.Count) { "{0} : {1:N0} ms ({2}/5 réponses)" -f $gr.Name, ($ok | Measure-Object -Average).Average, $ok.Count } else { "$($gr.Name) : pas de réponse" }
  }
  $pingResult.Text = ($lignes -join "`n") + "`nChoisis la région la plus basse dans les réglages de ton jeu."
})
$regions.add_Click({
  $regions.IsEnabled = $false; $essais.Clear(); $pingResult.Text = 'Test des serveurs...'
  foreach ($r in @(@('France','fr'), @('Royaume-Uni','gb'), @('Allemagne','de'))) {
    foreach ($n in 1..5) { [void]$essais.Add([pscustomobject]@{nom=$r[0]; t=(New-Object Net.NetworkInformation.Ping).SendPingAsync("ping-$($r[1]).ds.on.epicgames.com", 1500)}) }
  }
  $suivi.Start()
})
$neon = [Windows.Markup.XamlReader]::Parse('<LinearGradientBrush xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" StartPoint="0,0" EndPoint="0.5,0" SpreadMethod="Reflect"><GradientStop Color="#9E1530" Offset="0"/><GradientStop Color="#E5383B" Offset="0.6"/><GradientStop Color="#B8860B" Offset="1"/></LinearGradientBrush>')
$glisser = New-Object Windows.Media.TranslateTransform; $neon.RelativeTransform = $glisser
$glisser.BeginAnimation([Windows.Media.TranslateTransform]::XProperty, (Boucle 0 1 2))
foreach ($bt in $go, $zero, $appliquer) { $bt.Background = $neon }
$direct = @{t=$null; v=(New-Object 'System.Collections.Generic.List[double]'); p=(New-Object Net.NetworkInformation.Ping); jeu=$false}
$battement = New-Object Windows.Threading.DispatcherTimer
$battement.Interval = [TimeSpan]::FromSeconds(1)
$battement.add_Tick({
  $jeu = [bool]$partie.nom
  if ($jeu -and -not $direct.jeu) { $w.WindowState = 'Minimized' }
  $direct.jeu = $jeu
  if ($onglets.SelectedIndex -ne 3 -or $w.WindowState -eq 'Minimized') { return }
  $t = $direct.t
  if ($t) {
    if (-not $t.IsCompleted) { return }
    if ($t.Status -eq 'RanToCompletion' -and $t.Result.Status -eq 'Success') {
      $direct.v.Add($t.Result.RoundtripTime); if ($direct.v.Count -gt 60) { $direct.v.RemoveAt(0) }
      $directT.Text = "$($t.Result.RoundtripTime) ms"
      $haut = [Math]::Max(40, ($direct.v | Measure-Object -Maximum).Maximum)
      $pts = New-Object Windows.Media.PointCollection
      for ($i = 0; $i -lt $direct.v.Count; $i++) { $pts.Add([Windows.Point]::new($i * 9, 70 - 68 * $direct.v[$i] / $haut)) }
      $courbe.Points = $pts
    } else { $directT.Text = 'pas de réponse' }
  }
  $direct.t = $direct.p.SendPingAsync('1.1.1.1', 900)
})
$battement.Start()
$fermerApps.add_Click({
  $l = @(Get-Process chrome,msedge,firefox,opera,brave,Spotify,ms-teams -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 })
  if (-not $l.Count) { Dire 'Aucune appli lourde ouverte.'; return }
  if ([Windows.MessageBox]::Show("Fermer : $(($l.ProcessName | Sort-Object -Unique) -join ', ') ?", 'BoostPC', 'YesNo') -eq 'Yes') { $l | ForEach-Object { [void]$_.CloseMainWindow() }; Dire 'Fermeture demandée.' }
})
function Admin($cmd, $ok) {
  try { Lance $cmd; Dire $ok } catch { Dire 'Autorisation administrateur refusée.' }
}
$carte.add_Click({ Admin "Get-NetAdapter -Physical | Where-Object Status -eq Up | ForEach-Object { foreach (`$k in '*EEE','EnableGreenEthernet') { Set-NetAdapterAdvancedProperty -Name `$_.Name -RegistryKeyword `$k -RegistryValue 0 -ErrorAction SilentlyContinue } }; Stop-Service BITS,wuauserv,DoSvc -ErrorAction SilentlyContinue" 'Carte réseau optimisée, téléchargements Windows mis en pause.' })
$carteOff.add_Click({ Admin "Get-NetAdapter -Physical | ForEach-Object { foreach (`$k in '*EEE','*InterruptModeration','EnableGreenEthernet') { Reset-NetAdapterAdvancedProperty -Name `$_.Name -RegistryKeyword `$k -ErrorAction SilentlyContinue } }" 'Carte réseau remise par défaut.' })
$reseauInfo.add_Click({
  try {
    $cfg = Get-NetIPConfiguration | Where-Object { $_.NetAdapter.Status -eq 'Up' } | Select-Object -First 1
    $adapter = Get-NetAdapter -Name $cfg.InterfaceAlias -ErrorAction Stop
    $dns = (Get-DnsClientServerAddress -InterfaceIndex $adapter.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue).ServerAddresses -join ', '
    $gateway = ($cfg.IPv4DefaultGateway.NextHop -join ', ')
    $mtu = (Get-NetIPInterface -InterfaceIndex $adapter.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue).NlMtu
    $reseauDetails.Text = ("Interface : {0}`nType : {1} · état : {2}`nVitesse du lien : {3}`nPasserelle : {4}`nDNS IPv4 : {5}`nMTU IPv4 : {6}`nAdresse locale : {7}" -f $adapter.Name,$adapter.InterfaceDescription,$adapter.Status,$adapter.LinkSpeed,$gateway,$dns,$mtu,($cfg.IPv4Address.IPAddress -join ', '))
  } catch { $reseauDetails.Text = "Diagnostic réseau indisponible : $($_.Exception.Message)" }
})
$bufferTest.add_Click({ Start-Process 'https://speed.cloudflare.com/' })
$refreshHardware.add_Click({
  try {
    $ramModules = @(Get-CimInstance Win32_PhysicalMemory -ErrorAction Stop)
    $ramSpeed = ($ramModules | ForEach-Object { if ($_.ConfiguredClockSpeed) { $_.ConfiguredClockSpeed } else { $_.Speed } } | Where-Object { $_ } | Select-Object -Unique) -join ' / '
    $gpuInfo = (Get-CimInstance Win32_VideoController | Select-Object -ExpandProperty Name) -join ', '
    $refresh = (Get-CimInstance Win32_VideoController | Where-Object { $_.CurrentRefreshRate -gt 0 } | Select-Object -First 1 -ExpandProperty CurrentRefreshRate)
    $power = (powercfg /getactivescheme | Out-String).Trim()
    $latencyHardware.Text = ("RAM : {0} Go · fréquence configurée : {1} MHz`nGPU : {2}`nFréquence écran détectée par Windows : {3} Hz`nPlan d’alimentation : {4}" -f [Math]::Round($ci.TotalPhysicalMemory / 1GB,0),$(if($ramSpeed){$ramSpeed}else{'non détectée'}),$gpuInfo,$(if($refresh){$refresh}else{'non détectée'}),$power)
  } catch { $latencyHardware.Text = "Lecture matériel impossible : $($_.Exception.Message)" }
})
$fortniteConfig.add_Click({
  $folder = Join-Path $env:LOCALAPPDATA 'FortniteGame\Saved\Config\WindowsClient'
  if (Test-Path $folder) { Start-Process explorer.exe $folder } else { $latencyHardware.Text = "Dossier Fortnite introuvable à l’emplacement habituel : $folder" }
})
$capFrameLink.add_Click({ Start-Process 'https://www.capframex.com/' })
$gameVisuals.add_Click({
  if ($scene.Visibility -eq [Windows.Visibility]::Visible) {
    $scene.Visibility = [Windows.Visibility]::Collapsed
    $neige.Visibility = [Windows.Visibility]::Collapsed
    $gameVisuals.Content = 'Réactiver le décor de Noël'
    Dire 'Mode jeu discret activé : sapin 3D et animations masqués.'
  } else {
    $scene.Visibility = [Windows.Visibility]::Visible
    $neige.Visibility = [Windows.Visibility]::Visible
    $gameVisuals.Content = 'Activer le mode jeu discret'
    Dire 'Décor de Noël réactivé.'
  }
})
$raccourci.Visibility = 'Collapsed'
$w.add_ContentRendered({ [void]$w.Activate() })
# sapin : glisser pour tourner, molette pour zoomer
$tourne = [Windows.Media.Media3D.AxisAngleRotation3D]::new((Vec 0 1 0), 0)
$monde.Transform = [Windows.Media.Media3D.RotateTransform3D]::new($tourne)
$nlMonde.Transform = $monde.Transform
$vue = @{x=0}
$scene.Cursor = 'Hand'
$scene.add_MouseLeftButtonDown({ $vue.x = $_.GetPosition($scene).X; [void]$scene.CaptureMouse() })
$scene.add_MouseMove({ if ($scene.IsMouseCaptured) { $x = $_.GetPosition($scene).X; $tourne.Angle += ($x - $vue.x) * 0.6; $vue.x = $x } })
$scene.add_MouseLeftButtonUp({ $scene.ReleaseMouseCapture() })
$scene.add_MouseWheel({
  $z = [Math]::Max(7, [Math]::Min(15, $cam.Position.Z - $_.Delta / 240))
  $cam.BeginAnimation([Windows.Media.Media3D.PerspectiveCamera]::PositionProperty, $null)
  $cam.Position = Pt 0 3.1 $z
})
# etoiles filantes
$filante = New-Object Windows.Shapes.Line
$filante.X2 = 110; $filante.Y2 = 40; $filante.StrokeThickness = 3; $filante.Opacity = 0
$filante.Stroke = [Windows.Media.LinearGradientBrush]::new((Couleur '#00FFFFFF'), (Couleur '#FFFFE7A0'), 20)
$ciel2 = New-Object Windows.Threading.DispatcherTimer
$ciel2.Interval = [TimeSpan]::FromSeconds(4)
$ciel2.add_Tick({
  if (-not $neige.Children.Contains($filante)) { [void]$neige.Children.Add($filante) }
  $x = Get-Random -Maximum 700; $y = Get-Random -Minimum 40 -Maximum 220
  $filante.BeginAnimation([Windows.Controls.Canvas]::LeftProperty, (Vers $x ($x + 420) 1.2))
  $filante.BeginAnimation([Windows.Controls.Canvas]::TopProperty, (Vers $y ($y + 155) 1.2))
  $filante.BeginAnimation([Windows.UIElement]::OpacityProperty, [Windows.Media.Animation.DoubleAnimation]::new(1, 0, (Temps 1.3)))
})
$ciel2.Start()
# grande annonce quand on booste
function Annonce {
  $a = New-Object Windows.Controls.TextBlock
  $a.Text = '🎄 BOOST ACTIVÉ 🎄'; $a.FontSize = 58; $a.FontWeight = 'Bold'; $a.Width = 800; $a.TextAlignment = 'Center'
  $a.Foreground = Brosse '#FFD45C'
  [Windows.Controls.Canvas]::SetLeft($a, ($neige.ActualWidth - 800) / 2)
  [Windows.Controls.Canvas]::SetTop($a, $neige.ActualHeight / 2 - 50)
  $zoom = [Windows.Media.ScaleTransform]::new(); $a.RenderTransformOrigin = '0.5,0.5'; $a.RenderTransform = $zoom
  $zoom.BeginAnimation([Windows.Media.ScaleTransform]::ScaleXProperty, (Vers 0.2 1 0.6))
  $zoom.BeginAnimation([Windows.Media.ScaleTransform]::ScaleYProperty, (Vers 0.2 1 0.6))
  $fin = [Windows.Media.Animation.DoubleAnimation]::new(1, 0, (Temps 0.8)); $fin.BeginTime = [TimeSpan]::FromSeconds(1.6)
  $a.BeginAnimation([Windows.UIElement]::OpacityProperty, $fin)
  [void]$neige.Children.Add($a)
}
$go.add_Click({ Annonce }); $appliquer.add_Click({ Annonce })
# detection du jeu lance
$jeux = @{'FortniteClient-Win64-Shipping'='Fortnite'; 'RobloxPlayerBeta'='Roblox'; 'VALORANT-Win64-Shipping'='Valorant'; 'cs2'='Counter-Strike 2'; 'RocketLeague'='Rocket League'; 'r5apex'='Apex Legends'; 'r5apex_dx12'='Apex Legends'; 'GTA5'='GTA V'; 'GTA5_Enhanced'='GTA V'; 'League of Legends'='League of Legends'}
$exclus = '^(explorer|chrome|msedge|firefox|opera|brave|discord|obs64|vlc|powershell|steam|steamwebhelper|EpicGamesLauncher|RiotClient.*|Spotify|ApplicationFrameHost|SearchHost|ShellExperienceHost|StartMenuExperienceHost|TextInputHost|LockApp|wallpaper.*|POWERPNT|WINWORD|ms-teams|Zoom|RobloxStudioBeta)$'
$memo = @{j=$null}
function NomJeu($pr) {
  if (-not $pr -or $pr.Id -eq $PID -or $pr.ProcessName -match $exclus) { return }
  if ($jeux.ContainsKey($pr.ProcessName)) { return $jeux[$pr.ProcessName] }
  if ($pr.ProcessName -eq 'javaw' -and $pr.MainWindowTitle -like 'Minecraft*') { return 'Minecraft' }
  if ($pr.MainWindowTitle -eq 'Roblox') { return 'Roblox' }
  if ($pr.MainWindowHandle -ne 0 -and [BoostPC.Jeu]::Chemin($pr.Id) -match '\\(?:steamapps\\common|Epic Games|XboxGames)\\([^\\]+)\\') { return $matches[1] }
}
function Fiche($pr, $nom) { @{nom=$nom; exe=[BoostPC.Jeu]::Chemin($pr.Id); p=$pr} }
function Detecter {
  # 1. la fenetre au premier plan (tout jeu en plein ecran compte)
  $h = [BoostPC.Jeu]::GetForegroundWindow(); $id = [uint32]0
  [void][BoostPC.Jeu]::GetWindowThreadProcessId($h, [ref]$id)
  $pr = Get-Process -Id $id -ErrorAction SilentlyContinue
  $nom = NomJeu $pr
  if (-not $nom -and $pr -and $pr.Id -ne $PID -and $pr.ProcessName -notmatch $exclus) {
    $r = New-Object 'int[]' 4; [void][BoostPC.Jeu]::GetWindowRect($h, $r)
    if ($r[0] -le 0 -and $r[1] -le 0 -and $r[2] -ge [BoostPC.Jeu]::GetSystemMetrics(0) -and $r[3] -ge [BoostPC.Jeu]::GetSystemMetrics(1)) {
      $nom = if ($pr.MainWindowTitle) { $pr.MainWindowTitle } else { $pr.ProcessName }
    }
  }
  if ($nom) { $memo.j = Fiche $pr $nom; return $memo.j }
  # 2. le dernier jeu vu, tant qu'il tourne
  if ($memo.j -and (Get-Process -Id $memo.j.p.Id -ErrorAction SilentlyContinue)) { return $memo.j }
  $memo.j = $null
  # 3. un jeu deja ouvert
  foreach ($x in Get-Process -Name @($jeux.Keys) -ErrorAction SilentlyContinue) { $n = NomJeu $x; if ($n) { $memo.j = Fiche $x $n; return $memo.j } }
}
$memoJeu = @{id=$null}
function SuivreJeu {
  $fp = [uint32]0; [void][BoostPC.Jeu]::GetWindowThreadProcessId([BoostPC.Jeu]::GetForegroundWindow(), [ref]$fp)
  if ($memoJeu.id -and $memoJeu.id -eq $fp) { return }
  $j = Detecter
  if ($j -and $j.p.Id -eq $memoJeu.id) { return }
  $memoJeu.id = $j.p.Id
  [Diagnostics.Process]::GetCurrentProcess().PriorityClass = if ($j) { 'BelowNormal' } else { 'Normal' }
  if ($j -and $j.nom -ne $partie.nom) { Dire "Jeu détecté : $($j.nom)" }
  $partie.nom = $j.nom; $partie.exe = $j.exe
  $nom = if ($j) { $j.nom } else { '(jeu)' }
  $bGpu.Content = "$nom sur la carte graphique la plus puissante"
  $bIni.Content = "$nom en graphismes minimum"
  if ($j -and (Test-Path $sauve)) {
    if ($bGpu.IsChecked -and $j.exe) { try { Retenir $j.exe 'GpuPreference=2;' } catch {} }
  }
}
$veille = New-Object Windows.Threading.DispatcherTimer
$veille.Interval = [TimeSpan]::FromSeconds(10); $veille.add_Tick({ SuivreJeu }); $veille.Start()
SuivreJeu
# neige 3D autour du sapin
$blanc = Mat '#FFFFFF'; $blanc.Children.Add([Windows.Media.Media3D.EmissiveMaterial]::new((Brosse '#88FFFFFF')))
foreach ($i in 1..30) {
  $g = Groupe
  Objet $g $sphere $blanc (($alea.NextDouble() - 0.5) * 6) 0 (($alea.NextDouble() - 0.5) * 4) 0.025 0.025 0.025
  $t = [Windows.Media.Media3D.TranslateTransform3D]::new(); $g.Transform = $t
  $sec = 3 + 5 * $alea.NextDouble()
  $chute = Boucle 5.5 -0.2 $sec; $chute.BeginTime = [TimeSpan]::FromSeconds(-$sec * $alea.NextDouble())
  $t.BeginAnimation([Windows.Media.Media3D.TranslateTransform3D]::OffsetYProperty, $chute)
  $monde.Children.Add($g)
}
# bonhomme de neige
$neigeux = Mat '#F4FAFF'; $noir = Mat '#111111'
Objet $arbre $sphere $neigeux -2.2 0.15 0.9 0.45 0.45 0.45
Objet $arbre $sphere $neigeux -2.2 0.75 0.9 0.32 0.32 0.32
Objet $arbre $sphere $neigeux -2.2 1.2 0.9 0.22 0.22 0.22
foreach ($x in -2.28, -2.12) { Objet $arbre $sphere $noir $x 1.26 1.1 0.03 0.03 0.03 }
Objet $arbre $sphere (Mat '#FF7A00') -2.2 1.18 1.14 0.04 0.04 0.12
Objet $arbre $cube (Mat '#B51F38') -2.2 1.46 0.9 0.28 0.24 0.28
# deuxieme guirlande de perles qui scintillent
foreach ($i in 0..89) {
  $u = $i / 90; $r = 1.85 * (1 - $u) + 0.24; $ang = 3.14 - $i * 0.34
  Objet $arbre $sphere $lueurs[$i % 3] ($r * [Math]::Cos($ang)) (0.7 + 3.6 * $u) ($r * [Math]::Sin($ang)) 0.035 0.035 0.035
}
$zone = [Windows.SystemParameters]::WorkArea
$w.Width = [Math]::Min(1360, $zone.Width); $w.Height = [Math]::Min(780, $zone.Height)
$w.add_Deactivated({ if ($partie.nom) { $scene.Visibility = 'Hidden'; $neige.Visibility = 'Hidden' } })
$w.add_Activated({ if ($gameVisuals.Content -like 'Activer*') { $scene.Visibility = 'Visible'; $neige.Visibility = 'Visible' } })
$zoomBtn = [Windows.Input.MouseEventHandler]{ param($b, $ev)
  if ($b.RenderTransform -isnot [Windows.Media.ScaleTransform]) { $b.RenderTransformOrigin = [Windows.Point]::new(0.5, 0.5); $b.RenderTransform = New-Object Windows.Media.ScaleTransform }
  $cible = if ($b.IsMouseOver) { 1.05 } else { 1 }
  $za = [Windows.Media.Animation.DoubleAnimation]::new($cible, [Windows.Duration]::new([TimeSpan]::FromMilliseconds(150)))
  $b.RenderTransform.BeginAnimation([Windows.Media.ScaleTransform]::ScaleXProperty, $za)
  $b.RenderTransform.BeginAnimation([Windows.Media.ScaleTransform]::ScaleYProperty, $za) }
foreach ($evt in [Windows.UIElement]::MouseEnterEvent, [Windows.UIElement]::MouseLeaveEvent) { [Windows.EventManager]::RegisterClassHandler([Windows.Controls.Button], $evt, $zoomBtn) }
$zoneEcran = [Windows.SystemParameters]::WorkArea
$w.Width = [Math]::Min(1360, $zoneEcran.Width); $w.Height = [Math]::Min(780, $zoneEcran.Height)
$w.Title = "BoostPC v$version"
Add-Type -AssemblyName System.Drawing
$aimFichier = Join-Path $env:APPDATA 'BoostPC\aim.txt'
if (Test-Path $aimFichier) { $aimBoost.Content = 'Remettre ma souris' }
$aimBoost.add_Click({
  if (Test-Path $aimFichier) {
    [void][Souris]::SystemParametersInfo(4, 0, [int[]]((Get-Content $aimFichier) -split ','), 3)
    Remove-Item $aimFichier; $aimBoost.Content = 'Booster'; $aimEtat.Text = 'Réglage d’origine remis.'
  } else {
    $m = New-Object 'int[]' 3; [void][Souris]::SystemParametersInfo(3, 0, $m, 0)
    New-Item (Split-Path $aimFichier) -ItemType Directory -Force | Out-Null
    Set-Content $aimFichier ($m -join ',')
    [void][Souris]::SystemParametersInfo(4, 0, [int[]](0,0,0), 3)
    $aimBoost.Content = 'Remettre ma souris'; $aimEtat.Text = 'Accélération de la souris coupée.'
  }
})
$aimVue = @{exe=$null}
$aimMinuteur = New-Object Windows.Threading.DispatcherTimer
$aimMinuteur.Interval = [TimeSpan]::FromSeconds(3)
$aimMinuteur.add_Tick({
  $aimNom.Text = if ($partie.nom) { $partie.nom } else { 'Lance un jeu' }
  if ($partie.exe -eq $aimVue.exe) { return }
  $aimVue.exe = $partie.exe; $aimLogo.Source = $null
  if ($partie.exe) { try {
    $ico = [Drawing.Icon]::ExtractAssociatedIcon($partie.exe)
    $aimLogo.Source = [Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon($ico.Handle, [Windows.Int32Rect]::Empty, [Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
  } catch {} }
})
$aimMinuteur.Start()
$w.ShowDialog() | Out-Null
