<#
.SYNOPSIS
将指定的 .deb 包安装到选定的 WSL (Windows Subsystem for Linux) 实例中。
#>
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

Write-Host "iPlan自动化测量路径规划软件安装工具" -ForegroundColor Cyan
Write-Host "脚本版本：1.3" -ForegroundColor Cyan
Write-Host "Pwsh版本：$($PSVersionTable.PSVersion.ToString())($($PSVersionTable.PSEdition))" -ForegroundColor Cyan

Import-Module $PSScriptRoot\deb_install_tool.psm1

# ==============================================
# 步骤 1：检查 WSL 是否启用
# ==============================================

Write-Host "`n==============================================" -ForegroundColor Cyan
Write-Host "正在检查 WSL (Windows Subsystem for Linux) 是否启用..." -ForegroundColor Cyan
Write-Host "==============================================`n" -ForegroundColor Cyan


try {
    $wsl_output = $(wsl -e uname)
    if ($LASTEXITCODE -eq 0) {
        Write-Host "WSL 已安装" -ForegroundColor Green
        wsl --status
    }
    else {
        wsl --status
        Write-Host "WSL 未正确安装，请重新安装WSL后再试" -ForegroundColor Red
        exit 1
    }
}
catch {
    Write-Host "WSL 未安装，请先安装WSL后再试" -ForegroundColor Red
    exit 1
}


# ==============================================
# 步骤 2：获取并验证 .deb 包路径
# ==============================================

Write-Host "`n==============================================" -ForegroundColor Cyan
Write-Host "`获取并验证deb文件" -ForegroundColor Cyan
Write-Host "`==============================================" -ForegroundColor Cyan

$deb_file = ""

if ($args.Length -gt 0) {
    $deb_file = $args[0]
}
else {
	
    $deb_files = Get-ChildItem "$PSScriptRoot" -Filter vision3d-iplan-*.deb
	
    if ( $deb_files.Count -eq 0 ) {
        $deb_file = Read-Host "请输入 .deb 包的完整路径 "

        # 去除路径前后的引号（处理用户拖入文件时自动添加的引号）
        $deb_file = $deb_file.Trim('"')
    }
    else {
        $deb_file = ($deb_files | Sort-Object Name | Select-Object -Last 1).FullName
    }
}

# 验证文件是否存在且为 .deb 格式
if (-not (Test-Path -Path $deb_file -PathType Leaf)) {
    Write-Host "`n错误：找不到指定的文件（$deb_file），请检查路径是否正确。" -ForegroundColor Red
    exit 1
}
if (-not $deb_file.EndsWith(".deb", [StringComparison]::OrdinalIgnoreCase)) {
    Write-Host "`n错误：文件格式不正确，（$deb_file）请选择 .deb 格式的包。" -ForegroundColor Red
    exit 1
}

# 如果是相对路径转换为绝对路径
$deb_file = (Resolve-Path "$deb_file").ProviderPath

# 检测是否是UNC路径
if ($deb_file -like "\\*") {
    Write-Host "错误：不支持从UNC路径安装deb包（$deb_file），请将deb包和安装脚本拷贝到本地后再试。" -ForegroundColor Red
    exit 1
}

Write-Host "`n已检测到 .deb 包：$deb_file" -ForegroundColor Green

# ==============================================
# 步骤 3：获取所有已安装的 WSL 实例列表
# ==============================================
Write-Host "`n==============================================" -ForegroundColor Cyan
Write-Host "正在获取已安装的 WSL 实例列表..." -ForegroundColor Cyan
Write-Host "==============================================`n" -ForegroundColor Cyan

# 使用 wsl --list 命令获取实例列表，并按行分割
$wsl_output = wsl --list --quiet | Out-String -Stream | Where-Object { $_.Length -gt 1 }

# 过滤掉空行、标题行和无效信息，只保留实例名（第一列）
$wsl_dists = @(
    $wsl_output | 
    ForEach-Object { if ($_ -match '^(\S+)') { $matches[1] } } | 
    ForEach-Object { $_ -replace '[\x00]+', '' }
)

# 检查是否已安装WSL实例
if (-not $wsl_dists -or $wsl_dists.Count -eq 0) {
    Write-Host "`n错误：未检测到已安装的 WSL 实例，请安装一个实例后再试！" -ForegroundColor Red
    exit 1
}

$wsl_dist_idx = 1

# 显示带编号的实例列表（优化格式，确保编号连续）
Write-Host "检测到已安装的 WSL 实例：" -ForegroundColor Yellow
for ($i = 0; $i -lt $wsl_dists.Count; $i++) {
    # $wsl_output = wsl -d $wsl_dists[$i] -- bash -lc "which iPlan" 2>$null | Out-String
    $wsl_output = $null
    if ($wsl_output) {
        Write-Host "$($i + 1). $($wsl_dists[$i]) (已安装iPlan)"
        $wsl_dist_idx = $($i + 1)
    }
    else {
        Write-Host "$($i + 1). $($wsl_dists[$i])"
    }
}

# ==============================================
# 步骤 4：获取用户选择的 WSL 实例序号
# ==============================================
Write-Host "`n==============================================" -ForegroundColor Cyan

if ($wsl_dists.Count -gt 1) {
    do {
        $input_wsl_dist_idx = Read-Host "请输入WSL实例编号 (默认为 $wsl_dist_idx)"

        if ([string]::IsNullOrWhiteSpace($input_wsl_dist_idx)) {
            break
        }

        $parsed_wsl_dist_idx = 0
        if ([int]::TryParse($input_wsl_dist_idx, [ref]$parsed_wsl_dist_idx) -and $parsed_wsl_dist_idx -ge 1 -and $parsed_wsl_dist_idx -le $wsl_dists.Count) {
            $wsl_dist_idx = $parsed_wsl_dist_idx
            break
        }

        Write-Host "`n错误：无效的序号！请输入 1~$($wsl_dists.Count) 之间的数字。" -ForegroundColor Red
    } while ($true)
}

# 根据序号获取选中的实例名（数组索引从 0 开始，所以减 1）
$wsl_dist = $wsl_dists[[int]$wsl_dist_idx - 1]

Write-Host "`n已选择 WSL 实例：$wsl_dist" -ForegroundColor Green

# ==============================================
# 步骤 5：确认安装并执行
# ==============================================
Write-Host "`n==============================================" -ForegroundColor Cyan
$confirm = Read-Host "是否继续将该包安装到 $wsl_dist？(Y/N, 默认 Y)"

# 处理空输入（默认确认）
if ([string]::IsNullOrEmpty($confirm) -or $confirm.Trim().ToUpper() -eq 'Y') {
    Write-Host "`n==============================================" -ForegroundColor Cyan
    Write-Host "正在安装 .deb 包到 WSL 实例：$wsl_dist" -ForegroundColor Cyan
    Write-Host "提示：若提示输入密码，请输入 WSL 用户的 sudo 密码。" -ForegroundColor Yellow
    Write-Host "==============================================`n" -ForegroundColor Cyan

    # 将Windows路径转换到Linux路径
    $deb_file = wsl -e wslpath -a "$deb_file"

    $wsl_args = @(
        "-d", $wsl_dist,
        "--",
        "bash", "-ic", "`"sudo apt -f install '$deb_file'`""
    )
	
    Write-Host "执行命令: wsl.exe $($wsl_args -join ' ')"

    wsl.exe @wsl_args

    # 检查安装结果（$LASTEXITCODE 是外部命令的退出码，0 表示成功）
    if ($LASTEXITCODE -eq 0) {
        Write-Host "`n==============================================" -ForegroundColor Cyan
        Write-Host "iPlan自动化测量路径规划软件安装成功！" -ForegroundColor Green
		
        $start_lnk_dir = Join-Path -Path $HOME -ChildPath "AppData\Roaming\Microsoft\Windows\Start Menu\Programs\$wsl_dist"
		
        $is_lnk_found = $false

        # 不拷贝wsl生成的快捷方式
        if ($false -and (Test-Path "$start_lnk_dir")) {
            $start_lnks = Get-ChildItem -Path $start_lnk_dir -Filter *.lnk -File | Where-Object { $_.Name -like "*iPlan自动化测量路径规划软件*" }

            if ($start_lnks.Count -gt 0) {
                $start_lnk = $start_lnks | Select-Object -First 1
                $desktop_dir = [Environment]::GetFolderPath("Desktop")
                $desktop_lnk = Join-Path -Path $desktop_dir -ChildPath $start_lnk.Name

                Copy-Item -Path $start_lnk.FullName -Destination $desktop_lnk -Force
                $is_lnk_found = $true
                Write-Host "成功更新桌面快捷方式" -ForegroundColor Green
            }
            # else {
            #     Write-Warning "未找到此程序的快捷方式，WSL可能未正确生成快捷方式"
            # }
        }
        # else {
        #     Write-Warning "未找到此程序的快捷方式，WSL可能未正确生成快捷方式"
        # }

        # 未生成快捷方式手动生成快捷方式
        if (-not $is_lnk_found) {
            Write-Host "正在创建桌面快捷方式..." -ForegroundColor Cyan

            $desktop_file = "/usr/share/applications/vision3d-iplan.desktop"
            wsl -d $wsl_dist -- test -f $desktop_file
            if (-not $LASTEXITCODE -eq 0) {
                Write-Host "未找到桌面启动文件：$desktop_file" -ForegroundColor Red
                Write-Host "桌面快捷方式创建失败" -ForegroundColor Red
                exit 1
            }

            $desktop_content = wsl -d $wsl_dist -- cat $desktop_file
            $desktop_lines = $desktop_content -split "`n"

            # 遍历每行
            foreach ($line in $desktop_lines) {
                if ($line -match '^\s*Name=(.+)$') { $desktop_content_name = $matches[1] }
                if ($line -match '^\s*Exec=(.+)$') { $desktop_content_exec = $matches[1] }
                if ($line -match '^\s*Icon=(.+)$') { $desktop_content_icon = $matches[1] }
                if ($line -match '^\s*Comment=(.+)$') { $desktop_content_comment = $matches[1] }
            }

            # 当前用户数据目录
            $appdata_roaming = [Environment]::GetFolderPath([Environment+SpecialFolder]::ApplicationData)
            $iplan_user_data_dir = Join-Path $appdata_roaming "Vision3D/iPlan"
            $iplan_user_data_dir = Join-Path $iplan_user_data_dir $wsl_dist
            $iplan_user_data_icon_dir = Join-Path $iplan_user_data_dir "assets/icons"
            $iplan_icon_file_png = Join-Path $iplan_user_data_icon_dir "app-icon.png"
            $iplan_icon_file_ico = Join-Path $iplan_user_data_icon_dir "app-icon.ico"
            $iplan_icon_file_png_wsl = $iplan_icon_file_png -replace '\\', '/'
            $iplan_icon_file_wsl = wsl -d $wsl_dist -- wslpath -a $iplan_icon_file_png_wsl
            $iplan_icon_file_wsl = $iplan_icon_file_wsl.Trim()

            # 创建文件夹
            New-Item -Path $iplan_user_data_icon_dir -ItemType Directory -Force | Out-Null
            # 复制图标到Windows本地
            wsl -d $wsl_dist -- cp $desktop_content_icon $iplan_icon_file_wsl
            # 检查创建结果
            if (-not $LASTEXITCODE -eq 0) {
                Write-Host "复制程序图标失败：$LASTEXITCODE" -ForegroundColor Red
                Write-Host "桌面快捷方式创建失败" -ForegroundColor Red
                exit 1
            }
            
            Add-Type -AssemblyName System.Drawing

            # 将png转成ico格式
            ConvertPngToIco "$iplan_icon_file_png" "$iplan_icon_file_ico"
            
            # 桌面快捷方式路径
            $shortcut_name = "{0}({1}).lnk" -f $desktop_content_name, $wsl_dist
            $shortcut_path = Join-Path -Path "$env:USERPROFILE\Desktop" -ChildPath $shortcut_name

            # 创建 WScript.Shell COM 对象
            $WshShell = New-Object -ComObject WScript.Shell

            # 创建快捷方式对象
            $shortcut = $WshShell.CreateShortcut($shortcut_path)
            $shortcut.TargetPath = "`"C:\Program Files\WSL\wslg.exe`""
            $shortcut.Arguments = "-d $wsl_dist --cd `"~`" -- $desktop_content_exec"
            $shortcut.WorkingDirectory = "$env:USERPROFILE"
            $shortcut.IconLocation = "$iplan_icon_file_ico"
            $shortcut.Description = "$desktop_content_comment"
            $shortcut.Save()

            Write-Host "快捷方式已创建: $shortcut_path" -ForegroundColor Green
        }
    }
    else {
        Write-Host "`n==============================================" -ForegroundColor Red
        Write-Host "安装失败！退出码：$LASTEXITCODE" -ForegroundColor Red
        Write-Host "常见解决方案：" -ForegroundColor Yellow
        Write-Host "1. 权限不足：确保 WSL 用户有 sudo 权限（可执行 sudo -v 验证）" -ForegroundColor Yellow
        Write-Host "2. 包文件损坏：重新获取 .deb 包或检查文件完整性" -ForegroundColor Yellow
        Write-Host "3. 路径错误：确认 .deb 包路径在 Windows 中可访问（避免中文路径）" -ForegroundColor Yellow
        Write-Host "==============================================" -ForegroundColor Red
    }
}
else {
    Write-Host "`n安装已取消。" -ForegroundColor Yellow
}

exit 0