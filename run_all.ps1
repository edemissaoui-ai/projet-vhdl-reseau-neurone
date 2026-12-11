$ErrorActionPreference = "Stop"

function Invoke-ProjectStep {
    param(
        [string]$Name,
        [string]$Command,
        [string[]]$StepArguments
    )

    Write-Host "==> $Name"
    & $Command @StepArguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Name failed with exit code $LASTEXITCODE"
    }
}

Invoke-ProjectStep "train" "python" @(".\python\train.py")
Invoke-ProjectStep "export" "python" @(".\python\export.py")
Invoke-ProjectStep "rtlgen" "python" @(".\python\gen_rom_data.py")
Invoke-ProjectStep "verify" "python" @(".\python\verify.py")
Push-Location .\sim
try {
    Invoke-ProjectStep "sim" "vsim" @("-c", "-do", "run_modelsim.do")
}
finally {
    Pop-Location
}
