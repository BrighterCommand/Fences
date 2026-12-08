#! /usr/bin/env pwsh

$ErrorActionPreference = "Stop"
$project = Join-Path $PSScriptRoot "Paramore.Fences.Core.Benchmarks" "Paramore.Fences.Core.Benchmarks.csproj"
$artifacts = [System.IO.Directory]::CreateTempSubdirectory("fences-benchmark-")

Push-Location $PSScriptRoot
try {
    dotnet run -c Release -f net10.0 --project $project -- --runtimes net10.0 --job Dry `
        --filter '*CreationBenchmark.Fallback_V8' --exporters json --artifacts $artifacts.FullName
    if ($LASTEXITCODE -ne 0) {
        throw "The benchmark exited with code $LASTEXITCODE."
    }

    $report = Join-Path $artifacts.FullName "results" "Paramore.Fences.Core.Benchmarks.CreationBenchmark-report-full-compressed.json"
    $results = Get-Content $report -Raw | ConvertFrom-Json
    $child = @($results.Benchmarks | Where-Object { $_.Method -eq "Fallback_V8" -and $_.DisplayInfo -like "*Toolchain=net10.0*" })
    if ($child.Count -ne 1 -or $child[0].Statistics.N -lt 1) {
        throw "Expected a measurement from the .NET 10 Fallback_V8 child process."
    }
}
finally {
    Pop-Location
    Remove-Item -Recurse -Force $artifacts.FullName
}
