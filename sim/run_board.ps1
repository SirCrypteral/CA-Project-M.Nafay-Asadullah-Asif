# Board-level simulation: BoardTop (clock divider, BUFG, debounce, reset sync) with the real
# BOARD program images and full-length delays, checked in real seconds (sim/tb_board.v).
# Simulates several seconds of a 100 MHz clock, so each task takes a few minutes.
# Usage (from the project root):  powershell -ExecutionPolicy Bypass -File sim\run_board.ps1 [-Tasks "1,2"]
param([string]$Tasks = "1,2")
$vbin = "D:\Xilinx\Vivado\2020.1\bin"
$root = Split-Path -Parent $PSScriptRoot
$work = Join-Path $root "build_board"
New-Item -ItemType Directory -Force $work | Out-Null
Set-Location $work
Copy-Item "$root\mem\*.mem" $work -Force
$glbl = "D:/Xilinx/Vivado/2020.1/data/verilog/src/glbl.v"
$rtl  = Get-ChildItem "$root\rtl\*.v" | ForEach-Object { $_.FullName }

foreach ($n in ($Tasks -split ",")) {
    Write-Output "==================== tb_board, Task $n ===================="
    $def = if ($n -eq "1") { @("-d", "TASK1") } else { @() }   # ("=" cannot be passed through Vivado's .bat wrappers)
    & "$vbin\xvlog.bat" --nolog @def @rtl "$root\sim\tb_board.v" $glbl | Out-File "xvlog_task$n.log" -Encoding utf8
    if ($LASTEXITCODE -ne 0) { Write-Output "COMPILE FAILED (see build_board\xvlog_task$n.log)"; continue }
    & "$vbin\xelab.bat" --nolog -debug off -L unisims_ver -s "board$n" work.tb_board work.glbl | Out-File "xelab_task$n.log" -Encoding utf8
    if ($LASTEXITCODE -ne 0) { Write-Output "ELABORATION FAILED (see build_board\xelab_task$n.log)"; continue }
    $t0 = Get-Date
    & "$vbin\xsim.bat" --nolog "board$n" -runall | Tee-Object "sim_task$n.log" |
        Select-String -Pattern "PASS|FAIL|ALL TESTS|ERROR|simulated time|readmem" | ForEach-Object { $_.Line }
    Write-Output ("wall time: {0:N0} s" -f ((Get-Date) - $t0).TotalSeconds)
}
