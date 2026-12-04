# PROTOTYPE helpers (throwaway, branch prototype/1x-upgrade)
$ErrorActionPreference = 'Stop'
function Step($t) { Write-Host ""; Write-Host "==== $t ====" }
function Msi($argLine) {
    $p = Start-Process msiexec.exe -Wait -PassThru -ArgumentList $argLine
    Write-Host "msiexec $argLine -> exit $($p.ExitCode)"
    if ($p.ExitCode -ne 0) { throw "msiexec failed with $($p.ExitCode)" }
}
function GetP($o, $n, $a = $null) { $o.GetType().InvokeMember($n, 'GetProperty', $null, $o, $a) }
# All Windows Installer products named Quba, for all users and contexts.
# Context: 1 = per-user managed, 2 = per-user unmanaged, 4 = per-machine
function Find-Quba {
    $i = New-Object -ComObject WindowsInstaller.Installer
    $all = GetP $i 'ProductsEx' @('', 's-1-1-0', 7)
    $out = @()
    foreach ($p in $all) {
        $name = try { GetP $p 'InstallProperty' @('ProductName') } catch { '' }
        if ($name -ne 'Quba') { continue }
        $out += [pscustomobject]@{
            ProductCode = GetP $p 'ProductCode'
            Version     = GetP $p 'InstallProperty' @('VersionString')
            Context     = GetP $p 'Context'
            UserSid     = GetP $p 'UserSid'
            Location    = try { GetP $p 'InstallProperty' @('InstallLocation') } catch { '' }
        }
    }
    return , $out
}
function Show-State {
    Write-Host "-- Windows Installer products 'Quba':"
    Find-Quba | Format-Table -AutoSize | Out-String -Width 200 | Write-Host
    Write-Host "-- Uninstall entries (HKLM/HKCU):"
    foreach ($root in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall', 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall') {
        Get-ChildItem $root -ErrorAction SilentlyContinue | Get-ItemProperty | Where-Object { $_.DisplayName -like 'Quba*' } |
            ForEach-Object { Write-Host ("   {0}  {1}  {2}  {3}" -f $root.Split('\')[0], $_.PSChildName, $_.DisplayVersion, $_.InstallLocation) }
    }
    Write-Host "-- $env:ProgramFiles\Quba:"
    if (Test-Path "$env:ProgramFiles\Quba") { Get-ChildItem "$env:ProgramFiles\Quba" | ForEach-Object { Write-Host "   $($_.Name)" } } else { Write-Host "   (missing)" }
}
