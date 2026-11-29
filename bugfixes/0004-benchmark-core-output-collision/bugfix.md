# Out-of-process benchmarks load the wrong Core assembly

**Linked issue** [#55](https://github.com/BrighterCommand/Fences/issues/55)

**Status** Verified

## Symptom

The .NET 10 child process for `CreationBenchmark.Fallback_V8` fails to load
`Microsoft.Bcl.TimeProvider` while building a resilience pipeline.

## Suspected location

`bench/Paramore.Fences.Core.Benchmarks/Paramore.Fences.Core.Benchmarks.csproj`
references both Core and the legacy Fences project. The latter targets .NET 6
and references Core in `src/Paramore.Fences/Paramore.Fences.csproj`.

## Root-cause hypothesis

The child build places two target-framework variants of Core in one output directory.

## Confirmed root cause and evidence

BenchmarkDotNet gives the generated build a shared output directory. The benchmark
selects the .NET 8 Core directly, while legacy Fences builds the .NET 6 Core.
The DLL alongside the child executable matched the .NET 6 intermediate byte for
byte and differed from the .NET 8 intermediate. Only the older target requires
the TimeProvider compatibility package.

Running the benchmark with `--runtimes net10.0 --job Dry --filter '*CreationBenchmark.Fallback_V8'`
reproduced the assembly load exception in the child. The in-process job executed
the same method successfully.

## Scope notes

Keep the benchmark's referenced project outputs isolated by target framework.
Validate through the generated child executable and its benchmark report.

## Regression test

The Linux CI build runs `bench/test-out-of-process.ps1` after packaging. To run
it locally, use `pwsh -NoProfile -File bench/test-out-of-process.ps1`. The test checks for a
measurement from the .NET 10 child in a fresh BenchmarkDotNet report and checks
the benchmark exit code. On the original build the child threw
`FileNotFoundException`, recorded no measurement, and the test exited with code 1.

## Fix

`Directory.Build.props` removes the global `OutDir` and `OutputPath` properties
from project references in BenchmarkDotNet's generated project. MSBuild can then
build each reference in its own framework-specific output directory and copy
the compatible assembly to the child executable.

The regression test passed. The child’s Core DLL matched the SHA-256 hash of
the .NET 8 intermediate. The benchmark project built for .NET 8, 9, and 10
with warnings treated as errors.
