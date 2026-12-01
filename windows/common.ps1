$Repo = Split-Path -Parent $PSScriptRoot
$Servers = @((Get-Content -Raw -Path (Join-Path $Repo 'servers.json') | ConvertFrom-Json).servers)
$Toolchain = Get-Content -Raw -Path (Join-Path $Repo 'toolchain.json') | ConvertFrom-Json

$AdminsSid = '*S-1-5-32-544'
$SystemSid = '*S-1-5-18'
$BroadSids = @('S-1-1-0', 'S-1-5-11', 'S-1-5-32-545')
$WriteRights = 0x2 -bor 0x4 -bor 0x10 -bor 0x40 -bor 0x100 -bor 0x10000 -bor 0x40000 -bor 0x80000 -bor 0x10000000 -bor 0x40000000

function Invoke-Native {
    param([string]$File, [string[]]$Arguments)
    $output = & $File @Arguments 2>&1
    if ($LASTEXITCODE -ne 0) {
        $output | Write-Host
        throw "$File $($Arguments[0]) exited with $LASTEXITCODE"
    }
}

function Get-Layout {
    param([string]$Root)
    $app = Join-Path $Root 'app'
    return @{
        Root      = $Root
        App       = $app
        Services  = Join-Path $app 'services'
        StateRoot = Join-Path $Root 'state'
        LogRoot   = Join-Path $Root 'logs'
    }
}

function Get-ServerPath {
    param($Server, [hashtable]$Layout)
    $state = Join-Path $Layout.StateRoot $Server.id
    return @{
        State = $state
        Logs  = Join-Path $Layout.LogRoot $Server.id
        Temp  = Join-Path $state 'tmp'
    }
}

function Expand-Template {
    param([string]$Value, $Server, [hashtable]$Paths)
    $expanded = $Value.Replace('{port}', [string]$Server.port)
    $expanded = $expanded.Replace('{state}', $Paths.State).Replace('{logs}', $Paths.Logs)
    if ($expanded -ne $Value -and $Value -match '\{(state|logs)\}') { $expanded = $expanded -replace '/', '\' }
    return $expanded
}

function Get-ServerEnvironment {
    param($Server, [hashtable]$Paths)
    $environment = [ordered]@{}
    foreach ($entry in $Server.env.PSObject.Properties) {
        $environment[$entry.Name] = Expand-Template $entry.Value $Server $Paths
    }
    $environment['TEMP'] = $Paths.Temp
    $environment['TMP'] = $Paths.Temp
    return $environment
}

function Get-ServiceSid {
    param([string]$Service)
    $account = New-Object Security.Principal.NTAccount('NT SERVICE', $Service)
    return $account.Translate([Security.Principal.SecurityIdentifier]).Value
}

function Assert-NoBroadWrite {
    param([string[]]$Paths)
    foreach ($path in $Paths) {
        foreach ($rule in (Get-Acl -Path $path).Access) {
            if ($rule.AccessControlType -ne 'Allow') { continue }
            $sid = $rule.IdentityReference.Translate([Security.Principal.SecurityIdentifier]).Value
            if ($BroadSids -contains $sid -and ([int]$rule.FileSystemRights -band $WriteRights)) {
                throw "$path grants write access to $($rule.IdentityReference)"
            }
        }
    }
}

function Test-Endpoint {
    param([int]$Port)
    $body = '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"personal-mcp-verify","version":"0"}}}'
    try {
        $response = Invoke-WebRequest -Uri "http://127.0.0.1:$Port/mcp" -Method Post -Body $body -UseBasicParsing `
            -ContentType 'application/json' -Headers @{ Accept = 'application/json, text/event-stream' } -TimeoutSec 10
        return [string]$response.StatusCode
    }
    catch {
        return "error: $($_.Exception.Message)"
    }
}

function Test-Deployment {
    param($Servers, [int]$TimeoutSeconds)
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    $healthy = $true
    foreach ($server in $Servers) {
        do {
            $listeners = @(Get-NetTCPConnection -State Listen -LocalPort $server.port -ErrorAction SilentlyContinue)
            if ($listeners.Count -gt 0) { break }
            Start-Sleep -Seconds 1
        } while ((Get-Date) -lt $deadline)
        if ($listeners.Count -eq 0) {
            $status = 'not listening'
        }
        elseif (@($listeners | Where-Object { $_.LocalAddress -ne '127.0.0.1' }).Count -gt 0) {
            $status = 'listening beyond 127.0.0.1'
        }
        else {
            $status = Test-Endpoint $server.port
        }
        $ok = $status -eq '200'
        $healthy = $healthy -and $ok
        $mark = if ($ok) { 'ok  ' } else { 'FAIL' }
        Write-Host ('{0} {1,-28} 127.0.0.1:{2,-6} {3}' -f $mark, $server.service, $server.port, $status)
    }
    return $healthy
}
