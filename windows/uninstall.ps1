#Requires -Version 5.1
#Requires -RunAsAdministrator
[CmdletBinding()]
param(
    [string]$Root = (Join-Path $env:ProgramData 'personal-mcp'),
    [switch]$Purge
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'common.ps1')

$layout = Get-Layout -Root $Root
foreach ($server in $Servers) {
    if (-not (Get-Service -Name $server.service -ErrorAction SilentlyContinue)) { continue }
    Stop-Service -Name $server.service -ErrorAction SilentlyContinue
    Invoke-Native 'sc.exe' @('delete', $server.service)
}

Remove-Item -Recurse -Force -Path $layout.App, $layout.LogRoot -ErrorAction SilentlyContinue
if ($Purge) {
    Remove-Item -Recurse -Force -Path $layout.Root -ErrorAction SilentlyContinue
}
