# Final pre-board check: export the EXACT placed-and-routed design that is inside each bitstream
# (build_vivado\<program>\post_route.dcp, written by vivado/build_bitstream.tcl) as a gate-level
# netlist and run the board-level testbench sim/tb_board.v on it (real program, real timing).
# Gate level is slow: expect tens of minutes per task.
# Usage (from the project root):  powershell -ExecutionPolicy Bypass -File sim\run_postroute.ps1 [-Tasks "1,2"]
param([string]$Tasks = "1,2")
$vbin = "D:\Xilinx\Vivado\2020.1\bin"
$root = Split-Path -Parent $PSScriptRoot
$glbl = "D:/Xilinx/Vivado/2020.1/data/verilog/src/glbl.v"
$prog = @{ "1" = "task1_fsm"; "2" = "task2_arith" }

foreach ($n in ($Tasks -split ",")) {
    $name = $prog[$n]
    $dcp  = "$root\build_vivado\$name\post_route.dcp" -replace '\\', '/'
    $net  = "BoardTop_${name}_postroute.v"
    $work = Join-Path $root "build_postroute\task$n"   # one folder per task, so both can run at once
    New-Item -ItemType Directory -Force $work | Out-Null
    Set-Location $work
    Write-Output "==================== post-route netlist, Task $n ($name) ===================="
    Set-Content "export_task$n.tcl" "open_checkpoint {$dcp}`nwrite_verilog -force -mode funcsim $net" -Encoding ascii
    & "$vbin\vivado.bat" -mode batch -nojournal -log "export_task$n.log" -source "export_task$n.tcl" |
        Select-String -Pattern "ERROR|CRITICAL" | ForEach-Object { $_.Line }
    if (-not (Test-Path $net)) { Write-Output "NETLIST EXPORT FAILED (see build_postroute\task$n\export_task$n.log)"; continue }
    $def = @("-d", "NETLIST"); if ($n -eq "1") { $def += @("-d", "TASK1") }
    & "$vbin\xvlog.bat" --nolog @def $net "$root\sim\tb_board.v" $glbl | Out-File "xvlog_task$n.log" -Encoding utf8
    if ($LASTEXITCODE -ne 0) { Write-Output "COMPILE FAILED (see build_postroute\task$n\xvlog_task$n.log)"; continue }
    & "$vbin\xelab.bat" --nolog -debug off -L unisims_ver -s "post$n" work.tb_board work.glbl | Out-File "xelab_task$n.log" -Encoding utf8
    if ($LASTEXITCODE -ne 0) { Write-Output "ELABORATION FAILED (see build_postroute\task$n\xelab_task$n.log)"; continue }
    $t0 = Get-Date
    & "$vbin\xsim.bat" --nolog "post$n" -runall | Tee-Object "sim_task$n.log" |
        Select-String -Pattern "PASS|FAIL|ALL TESTS|ERROR|simulated time" | ForEach-Object { $_.Line }
    Write-Output ("wall time: {0:N0} s" -f ((Get-Date) - $t0).TotalSeconds)
}
