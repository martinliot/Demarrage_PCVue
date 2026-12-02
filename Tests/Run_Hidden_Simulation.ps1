# Run_Hidden_Simulation.ps1 - Runs the whole simulation (Hidden_Scenario.ps1) on a separate Windows
# desktop that is never shown: the watchdog, its icon, the fake PCVue windows and the "Open project"
# window live there, so nothing appears on the screen and the mouse and keyboard are not used.
# The watchdog clicks the version window by UI Automation inside that hidden desktop only.
# Usage (about 4 minutes): powershell -ExecutionPolicy Bypass -File Tests\Run_Hidden_Simulation.ps1
# Result: Tests\Logs\Simulation_result.txt (one OK / FAIL line per check) + watchdog log in Tests\Logs.
param([int]$MaxMinutes = 10)

Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class HiddenDesktop {
    [DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern IntPtr CreateDesktop(string name, IntPtr device, IntPtr mode, int flags, uint access, IntPtr security);
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct StartupInfo {
        public int cb; public string reserved; public string desktop; public string title;
        public int x, y, width, height, columns, rows, fill, flags; public short show, reserved2;
        public IntPtr reserved3, input, output, error;
    }
    [StructLayout(LayoutKind.Sequential)] struct ProcessInfo { public IntPtr process, thread; public int pid, tid; }
    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern bool CreateProcess(string app, string command, IntPtr pa, IntPtr ta, bool inherit, uint flags,
        IntPtr environment, string folder, ref StartupInfo si, out ProcessInfo pi);
    [DllImport("kernel32.dll")] static extern uint WaitForSingleObject(IntPtr handle, uint ms);

    // Starts $command on the desktop $name (created if needed) and waits for it to end.
    public static void Run(string name, string command, string folder, uint maxMs) {
        IntPtr desktop = CreateDesktop(name, IntPtr.Zero, IntPtr.Zero, 0, 0x10000000, IntPtr.Zero);
        if (desktop == IntPtr.Zero) throw new Exception("CreateDesktop error " + Marshal.GetLastWin32Error());
        StartupInfo si = new StartupInfo(); si.cb = Marshal.SizeOf(si); si.desktop = "WinSta0\\" + name;
        ProcessInfo pi;
        if (!CreateProcess(null, command, IntPtr.Zero, IntPtr.Zero, false, 0, IntPtr.Zero, folder, ref si, out pi))
            throw new Exception("CreateProcess error " + Marshal.GetLastWin32Error());
        WaitForSingleObject(pi.process, maxMs);
    }
}
'@

$root = Split-Path -Parent $PSScriptRoot
$scenario = Join-Path $PSScriptRoot 'Hidden_Scenario.ps1'
Write-Host 'Simulation running on a hidden desktop (about 4 minutes)...'
[HiddenDesktop]::Run('PCVueWatchdogTest', "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$scenario`"",
    $root, [uint32]($MaxMinutes * 60000))
Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Logs\Simulation_result.txt') -Encoding UTF8
