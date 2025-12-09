Import-Module $PSScriptRoot\wsl_install_tool.psm1

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# ==============================================
# 检测是否是管理员权限
# ==============================================
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")

if (-not $isAdmin) {
    Write-Host "当前不是管理员权限，请以管理员身份运行当前脚本" -ForegroundColor Red
    Exit 1
}

# ==============================================
# 检查系统版本
# ==============================================

Write-Host "`n==============================================" -ForegroundColor Cyan
Write-Host "正在检查操作系统版本..." -ForegroundColor Cyan
Write-Host "==============================================`n" -ForegroundColor Cyan

# Windows 10 1903: Build 18362
# Windows 10 21H2: Build 19044
# Windows 10 22H2: Build 19045
$ProgressPreference = 'SilentlyContinue'
$os = Get-CimInstance Win32_OperatingSystem
$os_edition = (Get-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion").EditionID
$pc_info = Get-ComputerInfo
$ProgressPreference = 'Continue'

Write-Host "操作系统名称: $($os.Caption)"
Write-Host "版本号: $($pc_info.WindowsVersion)"
Write-Host "内部版本号: $($pc_info.OsBuildNumber)"
Write-Host "体系架构: $($pc_info.OsArchitecture)"

if ($pc_info.OsBuildNumber -lt 18362) {
    Write-Host "当前操作系统版本过低，最低支持版本 Win10 21H2(Build 19044)，不支持家庭版操作系统。" -ForegroundColor Red
    exit 1
}

if ($os_edition -match 'Home') {
    Write-Host "不支持Windows家庭版操作系统" -ForegroundColor Red
    exit 1
}

# ==============================================
# 检查是否启用 CPU虚拟化
# ==============================================

Write-Host "`n==============================================" -ForegroundColor Cyan
Write-Host "正在检查 CPU虚拟化 是否启用..." -ForegroundColor Cyan
Write-Host "==============================================`n" -ForegroundColor Cyan

$is_vm = Test-IsVirtualMachine
if ($is_vm) {
    Write-Warning "检测到虚拟机环境，请确保嵌套虚拟化受支持"
}

$cpu = Get-CimInstance Win32_Processor
$hypervisor = (Get-CimInstance -ClassName Win32_ComputerSystem).HypervisorPresent
$support_mme = $cpu.VMMonitorModeExtensions
$vf_enabled = $cpu.VirtualizationFirmwareEnabled

# Write-Host hypervisor:$hypervisor
# Write-Host support_mme:$support_mme
# Write-Host vf_enabled:$vf_enabled

If ($hypervisor -or ($vf_enabled -and $support_mme)) {
    Write-Host "CPU 虚拟化已启用" -ForegroundColor Green
}
else {
    Write-Warning "系统未检测到CPU虚拟化支持，请在 BIOS 中启用CPU虚拟化技术"
    
    # 检查系统是否为 UEFI
    $uefi_enabled = $false
    try {
        $boot_mode = (bcdedit | Select-String "winload.efi")
        if ($boot_mode) { $uefi_enabled = $true }
    }
    catch {
        $uefi_enabled = $false
    }
    
    if (-not $uefi_enabled) {
        Write-Host "`n按下开机键后，接着快速按（Del、F2、F12或ESC）进入BIOS。" 
        Exit 1
    }

    # 询问用户
    $restart_now = Read-Host "是否现在重启并进入 BIOS ？(Y/N)"
    if ($restart_now -match '^[Yy]$') {
        Write-Host "系统将重启并进入 BIOS..."
        shutdown.exe /r /fw /t 5
    }

    Exit 1
}

# ==============================================
# 检查是否启用 Microsoft-Windows-Subsystem-Linux 与 VirtualMachinePlatform
# ==============================================

Write-Host "`n==============================================" -ForegroundColor Cyan
Write-Host "正在检查是否启用 Microsoft-Windows-Subsystem-Linux 与 VirtualMachinePlatform" -ForegroundColor Cyan
Write-Host "==============================================`n" -ForegroundColor Cyan

$win_features = @("Microsoft-Windows-Subsystem-Linux", "VirtualMachinePlatform")

foreach ($feature_name in $win_features) {
    $feature_state = (Get-WindowsOptionalFeature -Online -FeatureName $feature_name).State

    if ($feature_state -ne "Enabled") {
        Write-Warning "检测到 $feature_name 未启用，正在启用中..."
        $result = Enable-WindowsOptionalFeature -Online -FeatureName $feature_name -All -NoRestart
        $feature_state = (Get-WindowsOptionalFeature -Online -FeatureName $feature_name).State

        if ($feature_state -eq "Enabled") {
            Write-Host "启用 $feature_name 成功" -ForegroundColor Green
            $successList += $f
        }
        else {
            Write-Host "启用 $feature_name 失败" -ForegroundColor Red
            Exit 1
        }
    }
    else {
        Write-Host "已启用 $feature_name" -ForegroundColor Green
    }
}

# ==============================================
# 检查系统环境
# ==============================================
Write-Host "`n==============================================" -ForegroundColor Cyan
Write-Host "正在检查系统环境" -ForegroundColor Cyan
Write-Host "==============================================`n" -ForegroundColor Cyan
$robot_required = Test-PendingReboot;

if ($robot_required) {
    Write-Host "系统需要重启，请重启系统后再试。" -ForegroundColor Red
    Exit 1
}

if (Get-Command wsl.exe -ErrorAction SilentlyContinue) {
     
}
else {
    Write-Host "未检测到wsl.exe，请检查WSL安装是否完成" -ForegroundColor Red
    Exit 1
}

Write-Host "系统环境检查完成" -ForegroundColor Green

# ==============================================
# 检测或更新WSL
# ==============================================
Write-Host "`n==============================================" -ForegroundColor Cyan
Write-Host "正在更新WSL内核..." -ForegroundColor Cyan
Write-Host "==============================================`n" -ForegroundColor Cyan

wsl --version > $null

if ($LASTEXITCODE -eq 0) {
    Write-Host "受支持的WSL内核版本" -ForegroundColor Green
}
else {
    Write-Warning "不支持此WSL内核版本，请更新WSL内核后再试"
    $wsl_kernels = Get-ChildItem "$PSScriptRoot" -Filter wsl*.msi
    if ( $wsl_kernels.Count -gt 0 ) {
        $wsl_kernel = ($wsl_kernels | Sort-Object Name | Select-Object -Last 1).FullName    
        Write-Warning "检测到wsl内核安装包，正在安装：$wsl_kernel"
        Start-Process "msiexec.exe" -ArgumentList "/i `"$wsl_kernel`"" -Wait

        # 再次检测
        wsl --version > $null
        
        if ($LASTEXITCODE -eq 0) {
            Write-Host "WSL内核安装成功" -ForegroundColor Green
        }
        else {
            Write-Warning "WSL内核安装失败"
            Exit 1
        }
    }
    else {
        wsl --update

        if ($LASTEXITCODE -eq 0) {
            Write-Host "WSL内核更新成功" -ForegroundColor Green
        }
        else {
            Write-Warning "WSL内核更新失败，请检查网络连接（$LASTEXITCODE）"
            Exit 1
        }
    }
}

# ==============================================
# 获取并验证wsl镜像
# ==============================================
Write-Host "`n==============================================" -ForegroundColor Cyan
Write-Host "`获取并验证Linux系统镜像文件" -ForegroundColor Cyan
Write-Host "`==============================================" -ForegroundColor Cyan

$wsl_img = ""

if ($args.Length -gt 0) {
    $wsl_img = $args[0]
}
else {
    $wsl_imgs = Get-ChildItem "$PSScriptRoot" -Filter *.tar
	
    if ( $wsl_imgs.Count -eq 0 ) {
        $wsl_img = Read-Host "请输入Linux系统镜像路径（tar格式）"
        $wsl_img = $wsl_img.Trim('"')
    }
    else {
        $wsl_img = ($wsl_imgs | Sort-Object Name | Select-Object -Last 1).FullName
    }
}

if ([string]::IsNullOrEmpty($wsl_img)) {
    Write-Warning "Linux系统镜像路径为空，请指定镜像文件后再试"
    Exit 1
} 
# 验证文件是否存在
if (-not (Test-Path -Path $wsl_img -PathType Leaf)) {
    Write-Host "`n错误：找不到指定的文件（$wsl_img），请检查路径是否正确。" -ForegroundColor Red
    exit 1
}
# 验证文件是否存在且为 .tar 格式
if (-not $wsl_img.EndsWith(".tar", [StringComparison]::OrdinalIgnoreCase)) {
    Write-Host "`n错误：文件格式不正确（$wsl_img），请选择 .tar 格式的镜像。" -ForegroundColor Red
    exit 1
}

# 如果是相对路径转换为绝对路径
$wsl_img = (Resolve-Path "$wsl_img").ProviderPath

# 检测是否是UNC路径
if ($wsl_img -like "\\*") {
    #Write-Host "错误：不支持从UNC路径加载Linux系统镜像（$wsl_img），请将系统镜像拷贝到本地再试。" -ForegroundColor Red
    #exit 1
}

Write-Host "`n已检测到镜像文件：$wsl_img" -ForegroundColor Green

# ==============================================
# 获取并验证WSL实例名称
# ==============================================
Write-Host "`n==============================================" -ForegroundColor Cyan
Write-Host "`获取并验证WSL实例名称" -ForegroundColor Cyan
Write-Host "`==============================================" -ForegroundColor Cyan

# 使用 wsl --list 命令获取实例列表，并按行分割
# Out-String -Stream
# 将命令输出转换为 字符串数组，每行一个元素
# 如果不用 -Stream，会把整个输出合并成一个大字符串
# 使用 wsl --list 命令获取实例列表，并按行分割
$wsl_output = wsl --list --quiet | Out-String -Stream | Where-Object { $_.Length -gt 1 }

# 过滤掉空行、标题行和无效信息，只保留实例名（第一列）
$wsl_dists = @(
    $wsl_output | 
    ForEach-Object { if ($_ -match '^(\S+)') { $matches[1] } } | 
    ForEach-Object { $_ -replace '[\x00]+', '' }
)

if ($wsl_dists.Count -gt 0) {
    # 显示带编号的实例列表（优化格式，确保编号连续）
    Write-Host "`n已安装的 WSL 实例：" -ForegroundColor Green
    for ($i = 0; $i -lt $wsl_dists.Count; $i++) {
        Write-Host "$($i + 1). $($wsl_dists[$i])"
    }
}

$default_dist_name = Split-Path -Path $wsl_img -Leaf
$default_dist_name = $default_dist_name.Replace(" ", "")
$default_dist_name = $default_dist_name -replace '\.[^.]+$', ''

$dist_name = Read-Host "`n请输入WSL实例名称，请勿与已安装的实例重名（默认为 $default_dist_name）"
$dist_name = $dist_name.Trim('"').Replace(" ", "")

if ([string]::IsNullOrEmpty($dist_name)) {
    $dist_name = $default_dist_name
}

if ($wsl_dists -contains $dist_name) {
    # 不区分大小写
    Write-Host "实例名称已存在，请更换：$dist_name" -ForegroundColor Red
    Exit 1
}

Write-Host "`nWSL实例名称为：$dist_name" -ForegroundColor Green

# ==============================================
# 获取安装目录
# ==============================================
Write-Host "`n==============================================" -ForegroundColor Cyan
Write-Host "`获取并验证WSL实例安装位置" -ForegroundColor Cyan
Write-Host "`==============================================" -ForegroundColor Cyan

$install_dir = Read-Host "`n请输入WSL实例安装位置（默认为：C:\wsl\$dist_name）"
$install_dir = $install_dir.Trim('"')

if ([string]::IsNullOrEmpty($install_dir)) {
    $install_dir = "C:\wsl\$dist_name"
}

# 检查目录是否存在
if (-not (Test-Path $install_dir)) {
    try {
        New-Item -ItemType Directory -Path $install_dir -Force | Out-Null
        Write-Host "`n已创建目录：$install_dir" -ForegroundColor Green
    }
    catch {
        Write-Host "无法创建目录：$install_dir"
        Write-Host "错误信息：$($_.Exception.Message)" -ForegroundColor Red
        Exit 1
    }
}
else {
    # 检查目录是否为空
    $install_dir_items = Get-ChildItem -Path $install_dir
    if ($install_dir_items.Count -gt 0) {
        Write-Host "目录不为空，请切换其它目录：$install_dir" -ForegroundColor Red
        Exit 1
    }
}

Write-Host "`nWSL实例安装位置：$install_dir" -ForegroundColor Green

# ==============================================
# 安装WSL实例
# ==============================================
Write-Host "`n==============================================" -ForegroundColor Cyan
Write-Host "`正在安装WSL实例..." -ForegroundColor Cyan
Write-Host "`==============================================" -ForegroundColor Cyan

wsl.exe --import $dist_name $install_dir $wsl_img --version 2

if ($LASTEXITCODE -eq 0) {
    Write-Host "`nWSL实例安装成功" -ForegroundColor Green
}
else {
    Write-Host "`nWSL实例安装失败（$LASTEXITCODE）" -ForegroundColor Red
    Exit 1
}

wsl.exe --set-default $dist_name
Write-Host "`n已将WSL的默认实例设置为：$dist_name" -ForegroundColor Green