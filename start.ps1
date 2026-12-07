Push-Location -LiteralPath $PSScriptRoot
try {
    $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (-not (Test-Path -LiteralPath $vswhere)) {
        throw 'Visual Studio Installer was not found. Install Visual Studio Build Tools with the C++ workload.'
    }

    $devCmd = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -find 'Common7\Tools\VsDevCmd.bat'
    if (-not $devCmd) {
        throw 'MSVC x64 tools were not found. Add the C++ workload in Visual Studio Installer.'
    }

    # Import the environment from the batch file's cmd.exe process.
    $compilerEnv = & $env:ComSpec /d /c ('call "{0}" -no_logo -arch=x64 -host_arch=x64 && set' -f $devCmd)
    if ($LASTEXITCODE -ne 0) {
        throw "Visual Studio compiler setup failed: $($compilerEnv -join [Environment]::NewLine)"
    }

    foreach ($line in $compilerEnv) {
        if ($line -match '^([^=]+)=(.*)$') {
            Set-Item -LiteralPath "Env:$($Matches[1])" -Value $Matches[2]
        }
    }

    $launch = @'
import runpy
import sys
import threading

threading.stack_size(16 * 1024 * 1024)
sys.argv[0] = 'main.py'
runpy.run_path('main.py', run_name='__main__')
'@

    $env:TORCH_LOGS = 'recompiles'
    uv run python -c $launch @args
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
