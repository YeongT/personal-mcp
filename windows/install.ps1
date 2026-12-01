#Requires -Version 5.1
#Requires -RunAsAdministrator
[CmdletBinding()]
param(
    [string]$Root = (Join-Path $env:ProgramData 'personal-mcp'),
    [string]$ImportHome = $env:USERPROFILE,
    [int]$TimeoutSeconds = 90
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'common.ps1')

if ($env:PROCESSOR_ARCHITECTURE -ne 'AMD64') { throw 'only Windows x64 is supported' }
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$layout = Get-Layout -Root $Root
$work = Join-Path ([IO.Path]::GetTempPath()) ("personal-mcp-" + [guid]::NewGuid())
New-Item -ItemType Directory -Force -Path $work | Out-Null

function Save-Verified {
    param([string]$Url, [string]$Path, [string]$Sha256)
    Invoke-WebRequest -Uri $Url -OutFile $Path -UseBasicParsing
    $actual = (Get-FileHash -Algorithm SHA256 -Path $Path).Hash.ToLowerInvariant()
    if ($actual -ne $Sha256) { throw "checksum mismatch for $Url" }
}

function Install-Uv {
    $uv = $Toolchain.uv
    $asset = $uv.assets.'windows-x86_64'
    $target = Join-Path $layout.App "uv\$($uv.version)\uv.exe"
    if (-not (Test-Path $target)) {
        $zip = Join-Path $work $asset.file
        Save-Verified "https://github.com/astral-sh/uv/releases/download/$($uv.version)/$($asset.file)" $zip $asset.sha256
        Expand-Archive -Path $zip -DestinationPath (Join-Path $work 'uv')
        New-Item -ItemType Directory -Force -Path (Split-Path $target) | Out-Null
        Copy-Item (Get-ChildItem -Path (Join-Path $work 'uv') -Recurse -Filter 'uv.exe' | Select-Object -First 1).FullName $target
    }
    return $target
}

function Install-Environment {
    param([string]$Uv)
    $env:UV_PYTHON_INSTALL_DIR = Join-Path $layout.App 'python'
    $env:UV_PYTHON_PREFERENCE = 'only-managed'
    $env:UV_CACHE_DIR = Join-Path $work 'cache'
    $env:UV_NO_CONFIG = '1'
    Invoke-Native $Uv @('python', 'install', '--quiet', $Toolchain.python)
    foreach ($project in Get-ChildItem -Directory -Path (Join-Path $Repo 'servers')) {
        $env:UV_PROJECT_ENVIRONMENT = Join-Path $layout.App "venvs\$($project.Name)"
        Invoke-Native $Uv @('sync', '--quiet', '--frozen', '--no-dev', '--project', $project.FullName, '--python', $Toolchain.python)
    }
    Remove-Item Env:UV_PROJECT_ENVIRONMENT
}

function Install-WinSW {
    $winsw = $Toolchain.winsw
    $target = Join-Path $layout.App "winsw\$($winsw.version)\$($winsw.file)"
    if (-not (Test-Path $target)) {
        New-Item -ItemType Directory -Force -Path (Split-Path $target) | Out-Null
        Save-Verified "https://github.com/winsw/winsw/releases/download/v$($winsw.version)/$($winsw.file)" $target $winsw.sha256
    }
    return $target
}

function Format-Argument {
    param([string]$Value)
    if ($Value -match '[\s"]') { return '"' + ($Value -replace '"', '\"') + '"' }
    return $Value
}

function Write-ServiceXml {
    param($Server, [hashtable]$Paths)
    $x = { param($v) [Security.SecurityElement]::Escape([string]$v) }
    $command = Join-Path $layout.App "venvs\$($Server.project)\Scripts\$($Server.command).exe"
    $arguments = ($Server.args | ForEach-Object { Format-Argument (Expand-Template $_ $Server $Paths) }) -join ' '
    $envLines = foreach ($pair in (Get-ServerEnvironment $Server $Paths).GetEnumerator()) {
        "  <env name=`"$(& $x $pair.Key)`" value=`"$(& $x $pair.Value)`"/>"
    }
    $xml = @(
        '<service>'
        "  <id>$(& $x $Server.service)</id>"
        "  <name>$(& $x $Server.display_name)</name>"
        "  <description>$(& $x $Server.display_name) on 127.0.0.1:$($Server.port). Managed by personal-mcp.</description>"
        "  <executable>$(& $x $command)</executable>"
        "  <arguments>$(& $x $arguments)</arguments>"
        "  <workingdirectory>$(& $x $Paths.State)</workingdirectory>"
        $envLines
        "  <logpath>$(& $x $Paths.Logs)</logpath>"
        '  <log mode="roll-by-size"><sizeThreshold>10240</sizeThreshold><keepFiles>5</keepFiles></log>'
        '  <onfailure action="restart" delay="10 sec"/>'
        '  <resetfailure>1 hour</resetfailure>'
        '  <startmode>Automatic</startmode>'
        '  <stoptimeout>15 sec</stoptimeout>'
        '</service>'
    ) -join "`r`n"
    [IO.File]::WriteAllText((Join-Path $layout.Services "$($Server.service).xml"), $xml, (New-Object Text.UTF8Encoding $false))
}

function Register-Server {
    param($Server, [string]$WinSW)
    $exe = Join-Path $layout.Services "$($Server.service).exe"
    Copy-Item $WinSW $exe -Force
    if (-not (Get-Service -Name $Server.service -ErrorAction SilentlyContinue)) {
        Invoke-Native $exe @('install')
    }
    Invoke-Native 'sc.exe' @('config', $Server.service, 'obj=', "NT SERVICE\$($Server.service)")
    Invoke-Native 'sc.exe' @('sidtype', $Server.service, 'unrestricted')
}

function Import-State {
    param($Server, [hashtable]$Paths, [string]$FromHome)
    if (-not $Server.PSObject.Properties['import']) { return }
    foreach ($entry in $Server.import.PSObject.Properties) {
        $target = Join-Path $Paths.State $entry.Name
        if (Test-Path $target) { continue }
        $origin = $entry.Value -replace '^~', $FromHome -replace '/', '\'
        if (-not (Test-Path $origin)) {
            Write-Host "$($Server.id): $($entry.Name) missing, sign in or place it at $target"
            continue
        }
        Copy-Item -Path $origin -Destination $target -Recurse
        Write-Host "$($Server.id): imported $($entry.Name) from $origin"
    }
}

function Set-ServerAcl {
    param([hashtable]$Paths, [string]$Sid)
    foreach ($parent in @($layout.Root, $layout.StateRoot)) {
        Invoke-Native 'icacls.exe' @($parent, '/grant', "*${Sid}:(RA,RC,S)", '/Q')
    }
    Invoke-Native 'icacls.exe' @($layout.App, '/grant', "*${Sid}:(OI)(CI)RX", '/Q')
    Invoke-Native 'icacls.exe' @($Paths.Logs, '/grant', "*${Sid}:(OI)(CI)M", '/Q')
    $dirGrants = @('/grant:r', "${AdminsSid}:(OI)(CI)F", "${SystemSid}:(OI)(CI)F", "*${Sid}:(OI)(CI)F")
    $fileGrants = @('/grant:r', "${AdminsSid}:F", "${SystemSid}:F", "*${Sid}:F")
    $items = @(Get-Item $Paths.State) + @(Get-ChildItem -Path $Paths.State -Recurse -Force)
    foreach ($item in $items) {
        $grants = if ($item.PSIsContainer) { $dirGrants } else { $fileGrants }
        Invoke-Native 'icacls.exe' (@($item.FullName, '/inheritance:r') + $grants + @('/Q'))
        Invoke-Native 'icacls.exe' @($item.FullName, '/setowner', "*$Sid", '/Q')
    }
}

try {
    foreach ($dir in @($layout.Root, $layout.App, $layout.Services, $layout.StateRoot, $layout.LogRoot)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
    }
    Invoke-Native 'icacls.exe' @($layout.Root, '/inheritance:r', '/grant:r', "${AdminsSid}:(OI)(CI)F", "${SystemSid}:(OI)(CI)F", '/Q')
    Invoke-Native 'icacls.exe' @($layout.Root, '/setowner', $AdminsSid, '/Q')

    foreach ($server in $Servers) {
        Stop-Service -Name $server.service -ErrorAction SilentlyContinue
    }
    $uv = Install-Uv
    Install-Environment -Uv $uv
    $winsw = Install-WinSW

    foreach ($server in $Servers) {
        $paths = Get-ServerPath $server $layout
        foreach ($dir in @($paths.State, $paths.Logs)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
        Write-ServiceXml $server $paths
        Register-Server $server $winsw
        Import-State $server $paths $ImportHome
        New-Item -ItemType Directory -Force -Path $paths.Temp | Out-Null
        Set-ServerAcl $paths (Get-ServiceSid $server.service)
    }

    Assert-NoBroadWrite @($layout.Root, $layout.App, $layout.Services)
    foreach ($server in $Servers) { Start-Service -Name $server.service }
    if (-not (Test-Deployment -Servers $Servers -TimeoutSeconds $TimeoutSeconds)) { exit 1 }
}
finally {
    Remove-Item -Recurse -Force -Path $work -ErrorAction SilentlyContinue
}
