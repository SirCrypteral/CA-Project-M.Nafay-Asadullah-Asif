# Synthesise TopLevelProcessor with a short-delay program image, write Vivado's gate-level
# simulation netlist, and run sim/tb_netlist.v against it (checks the LED pins only).
# Usage (from the project root):  powershell -ExecutionPolicy Bypass -File sim\run_netlist.ps1
$vbin = "D:\Xilinx\Vivado\2020.1\bin"
$root = Split-Path -Parent $PSScriptRoot
$work = Join-Path $root "build_netlist"
New-Item -ItemType Directory -Force $work | Out-Null
Set-Location $work
Copy-Item "$root\mem\*.mem" $work -Force
$glbl = "D:/Xilinx/Vivado/2020.1/data/verilog/src/glbl.v"

foreach ($t in @(@{n=1; mem="task1_fsm_sim.mem"}, @{n=2; mem="task2_arith_sim.mem"})) {
    $net = "TopLevelProcessor_task$($t.n)_funcsim.v"
    $tcl = @"
read_verilog [glob {$($root -replace '\\','/')/rtl/*.v}]
synth_design -top TopLevelProcessor -part xc7a35tcpg236-1 -mode out_of_context -generic MEM_FILE=$($t.mem)
write_verilog -force -mode funcsim $net
"@
    Set-Content "synth_task$($t.n).tcl" $tcl -Encoding ascii
    & "$vbin\vivado.bat" -mode batch -nojournal -log "synth_task$($t.n).log" -source "synth_task$($t.n).tcl" |
        Select-String -Pattern "readmem|ERROR|CRITICAL" | ForEach-Object { $_.Line }
    $def = if ($t.n -eq 1) { @("-d", "TASK1") } else { @() }   # ("=" cannot be passed through Vivado's .bat wrappers)
    & "$vbin\xvlog.bat" --nolog @def $net "$root\sim\tb_netlist.v" $glbl | Out-File "xvlog_task$($t.n).log" -Encoding utf8
    & "$vbin\xelab.bat" --nolog -debug off -L unisims_ver -s "net$($t.n)" work.tb_netlist work.glbl | Out-File "xelab_task$($t.n).log" -Encoding utf8
    if ($LASTEXITCODE -ne 0) { Write-Output "ELABORATION FAILED (see build_netlist\xelab_task$($t.n).log)"; continue }
    & "$vbin\xsim.bat" --nolog "net$($t.n)" -runall |
        Select-String -Pattern "PASS|FAIL|ALL TESTS|ERROR" | ForEach-Object { $_.Line }
}
