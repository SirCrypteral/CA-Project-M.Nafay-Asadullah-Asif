# Run every self-checking testbench with Vivado's simulator (xvlog / xelab / xsim).
# Usage (from the project root):  powershell -ExecutionPolicy Bypass -File sim\run_xsim.ps1 [tb_name ...]
param([string[]]$Benches = @("pc_datapath_tb", "tb_isa", "tb_task1", "tb_task2_clamp", "tb_task2_arith", "tb_task2"))

$Benches = $Benches | ForEach-Object { $_ -split "," } | Where-Object { $_ }   # allow "a,b,c" from -File
$ErrorActionPreference = "Stop"
$vbin = "D:\Xilinx\Vivado\2020.1\bin"
$root = Split-Path -Parent $PSScriptRoot
$work = Join-Path $root "build_xsim"
New-Item -ItemType Directory -Force $work | Out-Null
Set-Location $work
Copy-Item "$root\mem\*.mem" $work -Force

$rtl = Get-ChildItem "$root\rtl\*.v" | Where-Object { $_.Name -ne "BoardTop.v" } | ForEach-Object { $_.FullName }

foreach ($tb in $Benches) {
    Write-Output "==================== $tb ===================="
    & "$vbin\xvlog.bat" --nolog -i "$root\sim" @rtl "$root\sim\$tb.v" | Out-File "$tb.xvlog.log" -Encoding utf8
    if ($LASTEXITCODE -ne 0) { Write-Output "COMPILE FAILED (see build_xsim\$tb.xvlog.log)"; continue }
    & "$vbin\xelab.bat" --nolog -debug off -s "${tb}_snap" "work.$tb" | Out-File "$tb.xelab.log" -Encoding utf8
    if ($LASTEXITCODE -ne 0) { Write-Output "ELABORATION FAILED (see build_xsim\$tb.xelab.log)"; continue }
    & "$vbin\xsim.bat" --nolog "${tb}_snap" -runall | Tee-Object "$tb.sim.log" |
        Select-String -Pattern "PASS|FAIL|ALL TESTS|ERROR|timeout" | ForEach-Object { $_.Line }
}
