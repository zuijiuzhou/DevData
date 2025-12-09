function Test-PendingReboot {
    $reboot = $false

    # 1. Windows Update
    if (Test-Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired") {
        $reboot = $true
    }

    # # 2. PendingFileRenameOperations
    # if (Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager" -Name "PendingFileRenameOperations" -ErrorAction SilentlyContinue) {
    #     $reboot = $true
    # }

    # 3. Component Based Servicing
    if (Test-Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending") {
        $reboot = $true
    }

    return $reboot
}

function Test-IsVirtualMachine {
    $cs = Get-CimInstance Win32_ComputerSystem
    $bios = Get-CimInstance Win32_BIOS

    $vm_indicators = @{
        "Hyper-V"      = "Virtual Machine|Microsoft Corporation"
        "VMware"       = "VMware"
        "VirtualBox"   = "VirtualBox|innotek"
        "Xen/KVM"      = "Xen|KVM|HVM domU"
        "Parallels"    = "Parallels"
    }

    foreach ($type in $vm_indicators.Keys) {
        $pattern = $vm_indicators[$type]
        if ($cs.Model -match $pattern -or $cs.Manufacturer -match $pattern -or
            $bios.Manufacturer -match $pattern -or $bios.SMBIOSBIOSVersion -match $pattern) {
            return $type
        }
    }

    # if ($cs.HypervisorPresent) { 
    #     return "可能虚拟化 (HypervisorPresent=True)" 
    # }

    return $false
}