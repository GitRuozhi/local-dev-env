param(
    [switch]$IncludeSensitive
)

function Protect-SensitiveText {
    param([string]$Value)
    if ($IncludeSensitive -or [string]::IsNullOrWhiteSpace($Value)) { return $Value }
    return '[REDACTED]'
}

function Protect-SensitiveList {
    param($Values)
    $arr = @($Values | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) })
    if ($IncludeSensitive -or $arr.Count -eq 0) { return $arr }
    return @('[REDACTED]')
}
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)

function Get-AssociationKey {
    param($Item, [string]$Fallback)
    if ($null -ne $Item -and -not [string]::IsNullOrWhiteSpace([string]$Item.UniqueId)) {
        return "uid:$([string]$Item.UniqueId)"
    }
    if ($null -ne $Item -and -not [string]::IsNullOrWhiteSpace([string]$Item.ObjectId)) {
        return "oid:$([string]$Item.ObjectId)"
    }
    return "fallback:$Fallback"
}

function Get-ScalarText {
    param($Value)
    if ($null -eq $Value) { return '' }
    return (@($Value) | ForEach-Object { [string]$_ }) -join ', '
}

function Get-Safe {
    param([scriptblock]$Query, $Default = $null)
    try {
        $value = & $Query
        if ($null -eq $value) { return $Default }
        return $value
    } catch { return $Default }
}

function Get-SafeList {
    param([scriptblock]$Query)
    $value = Get-Safe $Query
    if ($null -eq $value) { return @() }
    return @($value | Where-Object { $null -ne $_ })
}

function ConvertFrom-U16 {
    param($Value)
    if ($null -eq $Value) { return '' }
    return ((-join (@($Value) | ForEach-Object { if ([int]$_ -gt 0) { [char][int]$_ } }))).Trim()
}

$scannedAt = [DateTimeOffset]::Now
$operatingSystem = Get-CimInstance -ClassName Win32_OperatingSystem
$computerSystem = Get-CimInstance -ClassName Win32_ComputerSystem
$subsystemObjects = @(Get-StorageSubSystem)
$physicalObjects = @(Get-PhysicalDisk)
$poolObjects = @(Get-StoragePool)
$nonPrimordialPoolObjects = @($poolObjects | Where-Object { -not $_.IsPrimordial })
$diskObjects = @(Get-Disk)
$partitionObjects = @(Get-Partition)
$volumeObjects = @(Get-Volume)
$networkDiskObjects = @(Get-CimInstance -ClassName Win32_LogicalDisk -Filter 'DriveType = 4')

$subsystems = foreach ($subsystem in $subsystemObjects) {
    [ordered]@{
        AssociationKey = Get-AssociationKey $subsystem ([string]$subsystem.FriendlyName)
        UniqueId = [string]$subsystem.UniqueId
        ObjectId = [string]$subsystem.ObjectId
        FriendlyName = [string]$subsystem.FriendlyName
        HealthStatus = Get-ScalarText $subsystem.HealthStatus
        OperationalStatus = Get-ScalarText $subsystem.OperationalStatus
    }
}

$poolMembership = @{}
$poolMembersByKey = @{}
foreach ($pool in @($nonPrimordialPoolObjects) + @($poolObjects | Where-Object { $_.IsPrimordial })) {
    $poolKey = Get-AssociationKey $pool ([string]$pool.FriendlyName)
    $members = @(Get-PhysicalDisk -StoragePool $pool)
    $memberKeys = foreach ($member in $members) {
        $memberKey = Get-AssociationKey $member "$($member.DeviceId)|$($member.FriendlyName)|$($member.Size)"
        if (-not $pool.IsPrimordial -or -not $poolMembership.ContainsKey($memberKey)) {
            $poolMembership[$memberKey] = $poolKey
            $memberKey
        }
    }
    $poolMembersByKey[$poolKey] = @($memberKeys)
}

$diskPhysicalMap = @{}
foreach ($disk in $diskObjects) {
    try {
        $physicalMatch = @($disk | Get-PhysicalDisk | Select-Object -First 1)
        if ($physicalMatch.Count -gt 0) {
            $diskPhysicalMap[[int]$disk.Number] = Get-AssociationKey $physicalMatch[0] "$($physicalMatch[0].DeviceId)|$($physicalMatch[0].FriendlyName)|$($physicalMatch[0].Size)"
        }
    }
    catch {
    }
}

$virtualDiskKeyByOsDisk = @{}
$virtualDisks = @()
$storageTiers = @()
$tierKeysSeen = @{}
foreach ($pool in $nonPrimordialPoolObjects) {
    $poolKey = Get-AssociationKey $pool ([string]$pool.FriendlyName)
    foreach ($virtual in @(Get-VirtualDisk -StoragePool $pool)) {
        $virtualKey = Get-AssociationKey $virtual "$($virtual.FriendlyName)|$($virtual.Size)"
        $osDiskNumbers = @()
        try {
            foreach ($mappedDisk in @(Get-Disk -VirtualDisk $virtual)) {
                $osDiskNumbers += [int]$mappedDisk.Number
                $virtualDiskKeyByOsDisk[[int]$mappedDisk.Number] = $virtualKey
            }
        }
        catch {
        }

        $tierKeys = @()
        try {
            foreach ($tier in @(Get-StorageTier -VirtualDisk $virtual)) {
                $tierKey = Get-AssociationKey $tier "$($tier.FriendlyName)|$($tier.MediaType)|$($tier.Size)"
                $tierKeys += $tierKey
                if (-not $tierKeysSeen.ContainsKey($tierKey)) {
                    $tierKeysSeen[$tierKey] = $true
                    $matchingMemberKeys = @()
                    foreach ($memberKey in @($poolMembersByKey[$poolKey])) {
                        $member = $physicalObjects | Where-Object {
                            (Get-AssociationKey $_ "$($_.DeviceId)|$($_.FriendlyName)|$($_.Size)") -eq $memberKey
                        } | Select-Object -First 1
                        $tierMedia = [string]$tier.MediaType
                        $memberMedia = if ($null -eq $member) { '' } else { [string]$member.MediaType }
                        if (
                            -not [string]::IsNullOrWhiteSpace($tierMedia) -and
                            $tierMedia -ne 'Unspecified' -and
                            -not [string]::IsNullOrWhiteSpace($memberMedia) -and
                            $memberMedia -ne 'Unspecified' -and
                            $memberMedia -eq $tierMedia
                        ) {
                            $matchingMemberKeys += $memberKey
                        }
                    }
                    $storageTiers += [ordered]@{
                        AssociationKey = $tierKey
                        UniqueId = [string]$tier.UniqueId
                        ObjectId = [string]$tier.ObjectId
                        FriendlyName = [string]$tier.FriendlyName
                        MediaType = [string]$tier.MediaType
                        ResiliencySettingName = [string]$tier.ResiliencySettingName
                        Size = [long]$tier.Size
                        FootprintOnPool = [long]$tier.FootprintOnPool
                        NumberOfColumns = if ($null -eq $tier.NumberOfColumns) { $null } else { [int]$tier.NumberOfColumns }
                        Interleave = if ($null -eq $tier.Interleave) { $null } else { [long]$tier.Interleave }
                        PoolAssociationKey = $poolKey
                        VirtualDiskAssociationKey = $virtualKey
                        MemberPhysicalDiskKeys = @($matchingMemberKeys)
                    }
                }
            }
        }
        catch {
        }

        $virtualDisks += [ordered]@{
            AssociationKey = $virtualKey
            UniqueId = [string]$virtual.UniqueId
            ObjectId = [string]$virtual.ObjectId
            FriendlyName = [string]$virtual.FriendlyName
            HealthStatus = Get-ScalarText $virtual.HealthStatus
            OperationalStatus = Get-ScalarText $virtual.OperationalStatus
            ResiliencySettingName = [string]$virtual.ResiliencySettingName
            ProvisioningType = [string]$virtual.ProvisioningType
            NumberOfColumns = if ($null -eq $virtual.NumberOfColumns) { $null } else { [int]$virtual.NumberOfColumns }
            Interleave = if ($null -eq $virtual.Interleave) { $null } else { [long]$virtual.Interleave }
            Size = [long]$virtual.Size
            FootprintOnPool = [long]$virtual.FootprintOnPool
            PoolAssociationKey = $poolKey
            TierAssociationKeys = @($tierKeys)
            OsDiskNumbers = @($osDiskNumbers)
        }
    }
}

$physicalDisks = foreach ($physical in $physicalObjects) {
    $physicalKey = Get-AssociationKey $physical "$($physical.DeviceId)|$($physical.FriendlyName)|$($physical.Size)"
    $matchingDisk = $diskObjects | Where-Object { $diskPhysicalMap[[int]$_.Number] -eq $physicalKey } | Select-Object -First 1
    [ordered]@{
        AssociationKey = $physicalKey
        UniqueId = [string]$physical.UniqueId
        ObjectId = [string]$physical.ObjectId
        FriendlyName = [string]$physical.FriendlyName
        Model = [string]$physical.Model
        SerialNumber = Protect-SensitiveText ([string]$physical.SerialNumber)
        BusType = [string]$physical.BusType
        MediaType = [string]$physical.MediaType
        Size = [long]$physical.Size
        LogicalSectorSize = [long]$physical.LogicalSectorSize
        PhysicalSectorSize = [long]$physical.PhysicalSectorSize
        HealthStatus = Get-ScalarText $physical.HealthStatus
        OperationalStatus = Get-ScalarText $physical.OperationalStatus
        CanPool = [bool]$physical.CanPool
        CannotPoolReason = Get-ScalarText $physical.CannotPoolReason
        DeviceId = if ($null -eq $physical.DeviceId) { $null } else { [int]$physical.DeviceId }
        FirmwareVersion = [string]$physical.FirmwareVersion
        ProvisioningType = [string]$physical.ProvisioningType
        PhysicalLocation = [string]$physical.PhysicalLocation
        IsBoot = if ($null -eq $matchingDisk) { $false } else { [bool]$matchingDisk.IsBoot }
        IsSystem = if ($null -eq $matchingDisk) { $false } else { [bool]$matchingDisk.IsSystem }
        IsPageFile = if ($null -eq $matchingDisk) { $false } else { [bool]$matchingDisk.IsPageFile }
        IsCrashDump = if ($null -eq $matchingDisk) { $false } else { [bool]$matchingDisk.IsCrashDump }
        PoolAssociationKey = if ($poolMembership.ContainsKey($physicalKey)) { [string]$poolMembership[$physicalKey] } else { '' }
    }
}

$storagePools = foreach ($pool in $poolObjects) {
    $poolKey = Get-AssociationKey $pool ([string]$pool.FriendlyName)
    [ordered]@{
        AssociationKey = $poolKey
        UniqueId = [string]$pool.UniqueId
        ObjectId = [string]$pool.ObjectId
        FriendlyName = [string]$pool.FriendlyName
        IsPrimordial = [bool]$pool.IsPrimordial
        HealthStatus = Get-ScalarText $pool.HealthStatus
        OperationalStatus = Get-ScalarText $pool.OperationalStatus
        Size = [long]$pool.Size
        AllocatedSize = [long]$pool.AllocatedSize
        LogicalSectorSize = if ($null -eq $pool.LogicalSectorSize) { $null } else { [long]$pool.LogicalSectorSize }
        PhysicalSectorSize = if ($null -eq $pool.PhysicalSectorSize) { $null } else { [long]$pool.PhysicalSectorSize }
        ProvisioningTypeDefault = [string]$pool.ProvisioningTypeDefault
        SubsystemAssociationKey = if ($subsystemObjects.Count -eq 1) {
            Get-AssociationKey $subsystemObjects[0] ([string]$subsystemObjects[0].FriendlyName)
        } else { '' }
        MemberPhysicalDiskKeys = @($poolMembersByKey[$poolKey])
    }
}

$partitions = foreach ($partition in $partitionObjects) {
    $volume = $null
    try {
        $associatedVolume = @($partition | Get-Volume | Select-Object -First 1)
        if ($associatedVolume.Count -gt 0) {
            $volume = $associatedVolume[0]
        }
    }
    catch {
    }
    [ordered]@{
        DiskNumber = [int]$partition.DiskNumber
        PartitionNumber = [int]$partition.PartitionNumber
        Guid = [string]$partition.Guid
        Type = [string]$partition.Type
        MbrType = [string]$partition.MbrType
        GptType = [string]$partition.GptType
        Offset = [long]$partition.Offset
        Size = [long]$partition.Size
        IsBoot = [bool]$partition.IsBoot
        IsSystem = [bool]$partition.IsSystem
        DriveLetter = [string]$partition.DriveLetter
        FileSystemLabel = if ($null -eq $volume) { '' } else { [string]$volume.FileSystemLabel }
        FileSystem = if ($null -eq $volume) { '' } else { [string]$volume.FileSystem }
        AllocationUnitSize = if ($null -eq $volume -or $null -eq $volume.AllocationUnitSize) { $null } else { [long]$volume.AllocationUnitSize }
        SizeRemaining = if ($null -eq $volume) { 0 } else { [long]$volume.SizeRemaining }
        HealthStatus = if ($null -eq $volume) { '' } else { Get-ScalarText $volume.HealthStatus }
        OperationalStatus = if ($null -eq $volume) { '' } else { Get-ScalarText $volume.OperationalStatus }
        Path = if ($null -eq $volume) { '' } else { [string]$volume.Path }
        IsHidden = [bool]$partition.IsHidden
        DriveType = if ($null -eq $volume) { '' } else { [string]$volume.DriveType }
        VolumeUniqueId = if ($null -eq $volume) { '' } else { [string]$volume.UniqueId }
        VolumeObjectId = if ($null -eq $volume) { '' } else { [string]$volume.ObjectId }
    }
}

$networkDisks = foreach ($networkDisk in $networkDiskObjects) {
    [ordered]@{
        DeviceId = [string]$networkDisk.DeviceID
        VolumeName = [string]$networkDisk.VolumeName
        ProviderName = Protect-SensitiveText ([string]$networkDisk.ProviderName)
        FileSystem = [string]$networkDisk.FileSystem
        Size = if ($null -eq $networkDisk.Size) { 0 } else { [long]$networkDisk.Size }
        FreeSpace = if ($null -eq $networkDisk.FreeSpace) { 0 } else { [long]$networkDisk.FreeSpace }
    }
}

$osDisks = foreach ($disk in $diskObjects) {
    [ordered]@{
        Number = [int]$disk.Number
        FriendlyName = [string]$disk.FriendlyName
        UniqueId = [string]$disk.UniqueId
        PartitionStyle = [string]$disk.PartitionStyle
        Size = [long]$disk.Size
        IsBoot = [bool]$disk.IsBoot
        IsSystem = [bool]$disk.IsSystem
        IsOffline = [bool]$disk.IsOffline
        NumberOfPartitions = if ($null -eq $disk.NumberOfPartitions) { $null } else { [int]$disk.NumberOfPartitions }
        Path = [string]$disk.Path
        PhysicalDiskAssociationKey = if ($diskPhysicalMap.ContainsKey([int]$disk.Number)) { [string]$diskPhysicalMap[[int]$disk.Number] } else { '' }
        VirtualDiskAssociationKey = if ($virtualDiskKeyByOsDisk.ContainsKey([int]$disk.Number)) { [string]$virtualDiskKeyByOsDisk[[int]$disk.Number] } else { '' }
    }
}

$warnings = foreach ($tier in $storageTiers) {
    if (@($tier.MemberPhysicalDiskKeys).Count -eq 0) {
        [ordered]@{
            Code = 'TierDiskMappingUnavailable'
            Message = "No reliable physical-disk match was found for tier '$($tier.FriendlyName)'."
            AssociationKey = [string]$tier.AssociationKey
        }
    }
}

# ---------- Hardware inventory (read-only KS native collectors) ----------

$winNt = Get-Safe { Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction Stop }
$timeZone = Get-Safe { Get-CimInstance -ClassName Win32_TimeZone -ErrorAction Stop }
$licensedProduct = Get-Safe { @(Get-CimInstance -ClassName SoftwareLicensingProduct -Filter "PartialProductKey IS NOT NULL" -ErrorAction Stop | Where-Object { $_.LicenseStatus -eq 1 } | Select-Object -First 1) }
$adminUser = Get-Safe { Get-LocalUser -Name 'Administrator' -ErrorAction Stop }
$powerSchemeText = [string](Get-Safe { (& powercfg.exe /getactivescheme 2>$null) -join ' ' })
$powerPlan = ''
$powerMatches = [regex]::Matches($powerSchemeText, '\(([^()]*)\)')
if ($powerMatches.Count -gt 0) { $powerPlan = $powerMatches[$powerMatches.Count - 1].Groups[1].Value }
$biosMode = if (Get-Safe { Test-Path 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State' -ErrorAction Stop } $false) { 'UEFI' } else { 'Legacy' }
$allProcesses = @(Get-SafeList { @(Get-Process -ErrorAction Stop) })
$processThreads = Get-Safe { [long]($allProcesses | ForEach-Object { $_.Threads.Count } | Measure-Object -Sum).Sum } 0
$processHandles = Get-Safe { [long]($allProcesses | Measure-Object -Property Handles -Sum).Sum } 0
$installedCulture = [System.Globalization.CultureInfo]::InstalledUICulture
$currentRegion = [System.Globalization.RegionInfo]::CurrentRegion

$bios = Get-Safe { Get-CimInstance -ClassName Win32_BIOS -ErrorAction Stop }
$baseBoard = Get-Safe { Get-CimInstance -ClassName Win32_BaseBoard -ErrorAction Stop }

$processors = foreach ($cpu in @(Get-SafeList { @(Get-CimInstance -ClassName Win32_Processor -ErrorAction Stop) })) {
    [ordered]@{
        Name = [string]$cpu.Name
        MaxClockSpeed = if ($null -eq $cpu.MaxClockSpeed) { $null } else { [long]$cpu.MaxClockSpeed }
        NumberOfCores = if ($null -eq $cpu.NumberOfCores) { $null } else { [int]$cpu.NumberOfCores }
        NumberOfLogicalProcessors = if ($null -eq $cpu.NumberOfLogicalProcessors) { $null } else { [int]$cpu.NumberOfLogicalProcessors }
        L2CacheSize = if ($null -eq $cpu.L2CacheSize) { $null } else { [long]$cpu.L2CacheSize }
        L3CacheSize = if ($null -eq $cpu.L3CacheSize) { $null } else { [long]$cpu.L3CacheSize }
    }
}

$cpuCaches = foreach ($cache in @(Get-SafeList { @(Get-CimInstance -ClassName Win32_CacheMemory -ErrorAction Stop) })) {
    [ordered]@{
        Level = if ($null -eq $cache.Level) { $null } else { [int]$cache.Level }
        MaxCacheSize = if ($null -eq $cache.MaxCacheSize) { $null } else { [long]$cache.MaxCacheSize }
        Purpose = [string]$cache.Purpose
    }
}

$memoryArrays = foreach ($array in @(Get-SafeList { @(Get-CimInstance -ClassName Win32_PhysicalMemoryArray -ErrorAction Stop) })) {
    [ordered]@{
        MemoryDevices = if ($null -eq $array.MemoryDevices) { $null } else { [int]$array.MemoryDevices }
        MemoryErrorCorrection = if ($null -eq $array.MemoryErrorCorrection) { $null } else { [int]$array.MemoryErrorCorrection }
    }
}

$memoryDevices = foreach ($stick in @(Get-SafeList { @(Get-CimInstance -ClassName Win32_PhysicalMemory -ErrorAction Stop) })) {
    [ordered]@{
        Capacity = if ($null -eq $stick.Capacity) { $null } else { [long]$stick.Capacity }
        Speed = if ($null -eq $stick.Speed) { $null } else { [long]$stick.Speed }
        ConfiguredClockSpeed = if ($null -eq $stick.ConfiguredClockSpeed) { $null } else { [long]$stick.ConfiguredClockSpeed }
        SMBIOSMemoryType = if ($null -eq $stick.SMBIOSMemoryType) { $null } else { [int]$stick.SMBIOSMemoryType }
        PartNumber = ([string]$stick.PartNumber).Trim()
        DeviceLocator = [string]$stick.DeviceLocator
        BankLabel = [string]$stick.BankLabel
        Manufacturer = [string]$stick.Manufacturer
        SerialNumber = Protect-SensitiveText (([string]$stick.SerialNumber).Trim())
    }
}

$pageFileSettings = foreach ($setting in @(Get-SafeList { @(Get-CimInstance -ClassName Win32_PageFileSetting -ErrorAction Stop) })) {
    [ordered]@{
        Name = [string]$setting.Name
        InitialSize = if ($null -eq $setting.InitialSize) { $null } else { [long]$setting.InitialSize }
        MaximumSize = if ($null -eq $setting.MaximumSize) { $null } else { [long]$setting.MaximumSize }
    }
}

$pageFileUsages = foreach ($usage in @(Get-SafeList { @(Get-CimInstance -ClassName Win32_PageFileUsage -ErrorAction Stop) })) {
    [ordered]@{
        Name = [string]$usage.Name
        AllocBaseSize = if ($null -eq $usage.AllocBaseSize) { $null } else { [long]$usage.AllocBaseSize }
        CurrentUsage = if ($null -eq $usage.CurrentUsage) { $null } else { [long]$usage.CurrentUsage }
    }
}

$logicalVolumes = foreach ($logical in @(Get-SafeList { @(Get-CimInstance -ClassName Win32_LogicalDisk -ErrorAction Stop) })) {
    [ordered]@{
        DeviceID = [string]$logical.DeviceID
        DriveType = if ($null -eq $logical.DriveType) { $null } else { [int]$logical.DriveType }
        VolumeSerialNumber = Protect-SensitiveText ([string]$logical.VolumeSerialNumber)
        Compressed = if ($null -eq $logical.Compressed) { $null } else { [bool]$logical.Compressed }
        ProviderName = Protect-SensitiveText ([string]$logical.ProviderName)
    }
}

$diskDrives = foreach ($drive in @(Get-SafeList { @(Get-CimInstance -ClassName Win32_DiskDrive -ErrorAction Stop) })) {
    [ordered]@{
        Index = if ($null -eq $drive.Index) { $null } else { [int]$drive.Index }
        InterfaceType = [string]$drive.InterfaceType
        PNPDeviceID = [string]$drive.PNPDeviceID
        SCSIBus = if ($null -eq $drive.SCSIBus) { $null } else { [int]$drive.SCSIBus }
        SCSILogicalUnit = if ($null -eq $drive.SCSILogicalUnit) { $null } else { [int]$drive.SCSILogicalUnit }
        SCSIPort = if ($null -eq $drive.SCSIPort) { $null } else { [int]$drive.SCSIPort }
        SCSITargetId = if ($null -eq $drive.SCSITargetId) { $null } else { [int]$drive.SCSITargetId }
    }
}

$videoMemoryByDeviceId = @{}
$videoRegistryRoot = Get-Safe { [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SYSTEM\CurrentControlSet\Control\Video') }
if ($null -ne $videoRegistryRoot) {
    foreach ($subKeyName in $videoRegistryRoot.GetSubKeyNames()) {
        $settingsKey = Get-Safe { $videoRegistryRoot.OpenSubKey("$subKeyName\0000") }
        if ($null -eq $settingsKey) { continue }
        $matchingDeviceId = ([string](Get-Safe { $settingsKey.GetValue('MatchingDeviceId') })).Trim()
        $memoryBytes = Get-Safe { [int64]($settingsKey.GetValue('HardwareInformation.qwMemorySize')) }
        $settingsKey.Close()
        if ([string]::IsNullOrWhiteSpace($matchingDeviceId) -or $null -eq $memoryBytes -or $memoryBytes -le 0) { continue }
        $videoMemoryByDeviceId[$matchingDeviceId.ToLowerInvariant()] = $memoryBytes
    }
    $videoRegistryRoot.Close()
}
$videoControllers = foreach ($controller in @(Get-SafeList { @(Get-CimInstance -ClassName Win32_VideoController -ErrorAction Stop) })) {
    $pnpId = ([string]$controller.PNPDeviceID).Trim()
    $locationInfo = [string](Get-Safe { (Get-PnpDeviceProperty -InstanceId $pnpId -KeyName 'DEVPKEY_Device_LocationInfo' -ErrorAction Stop).Data })
    $dedicatedBytes = $null
    if (-not [string]::IsNullOrWhiteSpace($pnpId)) {
        $pnpIdLower = $pnpId.ToLowerInvariant()
        foreach ($knownDeviceId in $videoMemoryByDeviceId.Keys) {
            if ($pnpIdLower.StartsWith($knownDeviceId)) {
                $dedicatedBytes = $videoMemoryByDeviceId[$knownDeviceId]
                break
            }
        }
    }
    [ordered]@{
        Name = [string]$controller.Name
        DriverVersion = [string]$controller.DriverVersion
        AdapterRAM = if ($null -eq $controller.AdapterRAM) { $null } else { [long]$controller.AdapterRAM }
        DedicatedMemoryBytes = $dedicatedBytes
        CurrentHorizontalResolution = if ($null -eq $controller.CurrentHorizontalResolution) { $null } else { [int]$controller.CurrentHorizontalResolution }
        CurrentVerticalResolution = if ($null -eq $controller.CurrentVerticalResolution) { $null } else { [int]$controller.CurrentVerticalResolution }
        CurrentRefreshRate = if ($null -eq $controller.CurrentRefreshRate) { $null } else { [int]$controller.CurrentRefreshRate }
        CurrentBitsPerPixel = if ($null -eq $controller.CurrentBitsPerPixel) { $null } else { [int]$controller.CurrentBitsPerPixel }
        PNPDeviceID = $pnpId
        LocationInfo = $locationInfo
        Status = [string]$controller.Status
    }
}

$wmiMonitors = @(Get-SafeList { @(Get-CimInstance -Namespace 'root\wmi' -ClassName WmiMonitorID -ErrorAction Stop) })
$screens = @(Get-SafeList {
    Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
    [System.Windows.Forms.Screen]::AllScreens
})
$monitorCount = [Math]::Max($wmiMonitors.Count, $screens.Count)
$monitors = for ($monitorIndex = 0; $monitorIndex -lt $monitorCount; $monitorIndex++) {
    $wmiMonitor = if ($monitorIndex -lt $wmiMonitors.Count) { $wmiMonitors[$monitorIndex] } else { $null }
    $screen = if ($monitorIndex -lt $screens.Count) { $screens[$monitorIndex] } else { $null }
    [ordered]@{
        Manufacturer = if ($null -eq $wmiMonitor) { '' } else { ConvertFrom-U16 $wmiMonitor.ManufacturerName }
        ProductCode = if ($null -eq $wmiMonitor) { '' } else { ConvertFrom-U16 $wmiMonitor.ProductCodeID }
        UserFriendlyName = if ($null -eq $wmiMonitor) { '' } else { ConvertFrom-U16 $wmiMonitor.UserFriendlyName }
        YearOfManufacture = if ($null -eq $wmiMonitor -or $null -eq $wmiMonitor.YearOfManufacture) { $null } else { [int]$wmiMonitor.YearOfManufacture }
        DeviceName = if ($null -eq $screen) { '' } else { [string]$screen.DeviceName }
        HorizontalPosition = if ($null -eq $screen) { $null } else { [int]$screen.Bounds.X }
        VerticalPosition = if ($null -eq $screen) { $null } else { [int]$screen.Bounds.Y }
        Primary = if ($null -eq $screen) { $null } else { [bool]$screen.Primary }
        HorizontalResolution = if ($null -eq $screen) { $null } else { [int]$screen.Bounds.Width }
        VerticalResolution = if ($null -eq $screen) { $null } else { [int]$screen.Bounds.Height }
        BitsPerPixel = if ($null -eq $screen) { $null } else { [int]$screen.BitsPerPixel }
    }
}

$allNetIpAddresses = @(Get-SafeList { @(Get-NetIPAddress -ErrorAction Stop) })
$allNetInterfaces = @(Get-SafeList { @(Get-NetIPInterface -AddressFamily IPv4 -ErrorAction Stop) })
$allDnsClients = @(Get-SafeList { @(Get-DnsClientServerAddress -AddressFamily IPv4 -ErrorAction Stop) })
$allDefaultRoutes = @(Get-SafeList { @(Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction Stop) })
$networkAdapters = foreach ($adapter in @(Get-SafeList { @(Get-NetAdapter -ErrorAction Stop) })) {
    $interfaceIndex = [int]$adapter.ifIndex
    $ipv4Addresses = @($allNetIpAddresses | Where-Object { $_.InterfaceIndex -eq $interfaceIndex -and $_.AddressFamily -eq 'IPv4' } | ForEach-Object { [string]$_.IPAddress })
    $ipv6Addresses = @($allNetIpAddresses | Where-Object { $_.InterfaceIndex -eq $interfaceIndex -and $_.AddressFamily -eq 'IPv6' } | ForEach-Object { [string]$_.IPAddress })
    $dhcp = [string]($allNetInterfaces | Where-Object { $_.InterfaceIndex -eq $interfaceIndex } | Select-Object -First 1 | ForEach-Object { $_.Dhcp })
    $dnsServers = @($allDnsClients | Where-Object { $_.InterfaceIndex -eq $interfaceIndex } | ForEach-Object { @($_.ServerAddresses) } | ForEach-Object { $_ })
    $gateways = @($allDefaultRoutes | Where-Object { $_.InterfaceIndex -eq $interfaceIndex } | ForEach-Object { [string]$_.NextHop })
    [ordered]@{
        Name = [string]$adapter.Name
        InterfaceDescription = [string]$adapter.InterfaceDescription
        LinkSpeed = [string]$adapter.LinkSpeed
        Status = [string]$adapter.Status
        MacAddress = Protect-SensitiveText (([string]$adapter.MacAddress) -replace '-', '')
        IPv4Addresses = @(Protect-SensitiveList $ipv4Addresses)
        IPv6Addresses = @(Protect-SensitiveList $ipv6Addresses)
        Dhcp = $dhcp
        DnsServers = @(Protect-SensitiveList $dnsServers)
        DefaultGateways = @(Protect-SensitiveList $gateways)
    }
}

$winBatteries = @(Get-SafeList { @(Get-CimInstance -ClassName Win32_Battery -ErrorAction Stop) })
$batteryStatic = @(Get-SafeList { @(Get-CimInstance -Namespace 'root\wmi' -ClassName BatteryStaticData -ErrorAction Stop) })
$batteryRuntime = @(Get-SafeList { @(Get-CimInstance -Namespace 'root\wmi' -ClassName BatteryStatus -ErrorAction Stop) })
$batteries = for ($batteryIndex = 0; $batteryIndex -lt $winBatteries.Count; $batteryIndex++) {
    $battery = $winBatteries[$batteryIndex]
    $static = if ($batteryIndex -lt $batteryStatic.Count) { $batteryStatic[$batteryIndex] } else { $null }
    $runtime = if ($batteryIndex -lt $batteryRuntime.Count) { $batteryRuntime[$batteryIndex] } else { $null }
    $designCapacity = if ($null -ne $static -and $null -ne $static.DesignedCapacity) { [long]$static.DesignedCapacity }
        elseif ($null -ne $battery.DesignCapacity) { [long]$battery.DesignCapacity }
        else { $null }
    [ordered]@{
        Name = [string]$battery.Name
        DesignCapacity = $designCapacity
        RemainingCapacity = if ($null -eq $runtime -or $null -eq $runtime.RemainingCapacity) { $null } else { [long]$runtime.RemainingCapacity }
        BatteryStatus = if ($null -eq $battery.BatteryStatus) { $null } else { [int]$battery.BatteryStatus }
        EstimatedChargeRemaining = if ($null -eq $battery.EstimatedChargeRemaining) { $null } else { [int]$battery.EstimatedChargeRemaining }
    }
}

$hardware = [ordered]@{
    ComputerSystem = [ordered]@{
        Manufacturer = [string]$computerSystem.Manufacturer
        Model = [string]$computerSystem.Model
        SystemType = [string]$computerSystem.SystemType
        UserName = Protect-SensitiveText ([string]$computerSystem.UserName)
    }
    OperatingSystem = [ordered]@{
        Caption = [string]$operatingSystem.Caption
        DisplayVersion = [string]$winNt.DisplayVersion
        ReleaseId = [string]$winNt.ReleaseId
        BuildNumber = [string]$operatingSystem.BuildNumber
        UBR = [string]$winNt.UBR
        Activated = [bool]($null -ne $licensedProduct -and @($licensedProduct).Count -gt 0)
        MUILanguages = @(Get-Safe { @($operatingSystem.MUILanguages) })
        InstalledUICulture = [string]$installedCulture.Name
        RegionName = [string]$currentRegion.Name
        TimeZoneCaption = if ($null -eq $timeZone) { '' } else { [string]$timeZone.Caption }
        TimeZoneStandardName = if ($null -eq $timeZone) { '' } else { [string]$timeZone.StandardName }
        AdministratorDisabled = if ($null -eq $adminUser) { $null } else { -not [bool]$adminUser.Enabled }
        PowerPlan = $powerPlan
        InstallDate = if ($null -eq $operatingSystem.InstallDate) { '' } else { ([DateTimeOffset]$operatingSystem.InstallDate).ToString('o') }
        SystemDirectory = [string]$operatingSystem.SystemDirectory
        Processes = [int]$allProcesses.Count
        Threads = $processThreads
        Handles = $processHandles
    }
    Bios = [ordered]@{
        Mode = $biosMode
        Version = if ($null -eq $bios) { '' } else { [string]$bios.SMBIOSBIOSVersion }
        Manufacturer = if ($null -eq $bios) { '' } else { [string]$bios.Manufacturer }
        ReleaseDate = if ($null -eq $bios -or $null -eq $bios.ReleaseDate) { '' } else { ([DateTimeOffset]$bios.ReleaseDate).ToString('o') }
    }
    BaseBoard = [ordered]@{
        Product = if ($null -eq $baseBoard) { '' } else { [string]$baseBoard.Product }
        Manufacturer = if ($null -eq $baseBoard) { '' } else { [string]$baseBoard.Manufacturer }
        SerialNumber = if ($null -eq $baseBoard) { '' } else { Protect-SensitiveText (([string]$baseBoard.SerialNumber).Trim()) }
        Version = if ($null -eq $baseBoard) { '' } else { [string]$baseBoard.Version }
    }
    Processors = @($processors)
    CpuCaches = @($cpuCaches)
    MemoryArrays = @($memoryArrays)
    MemoryDevices = @($memoryDevices)
    PageFileSettings = @($pageFileSettings)
    PageFileUsages = @($pageFileUsages)
    VideoControllers = @($videoControllers)
    Monitors = @($monitors)
    NetworkAdapters = @($networkAdapters)
    Batteries = @($batteries)
}

[ordered]@{
    ScannedAt = $scannedAt.ToString('o')
    Computer = [ordered]@{
        Name = [string]$computerSystem.Name
        WindowsProductName = [string]$operatingSystem.Caption
        WindowsVersion = [string]$operatingSystem.Version
        OsBuild = [string]$operatingSystem.BuildNumber
        LastBootTime = ([DateTimeOffset]$operatingSystem.LastBootUpTime).ToString('o')
    }
    StorageSubsystems = @($subsystems)
    PhysicalDisks = @($physicalDisks)
    StoragePools = @($storagePools)
    StorageTiers = @($storageTiers)
    VirtualDisks = @($virtualDisks)
    OsDisks = @($osDisks)
    Partitions = @($partitions)
    NetworkDisks = @($networkDisks)
    LogicalVolumes = @($logicalVolumes)
    DiskDrives = @($diskDrives)
    Hardware = $hardware
    Warnings = @($warnings)
} | ConvertTo-Json -Depth 12 -Compress

