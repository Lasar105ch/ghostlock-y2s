param(
  [Parameter(Mandatory = $true)][string]$NdkRoot,
  [switch]$AllowUnverifiedProfile
)

$ErrorActionPreference = 'Stop'
if (!$AllowUnverifiedProfile) {
  throw 'This is a research-only compile check. Pass -AllowUnverifiedProfile to continue.'
}

$repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$prebuilt = Join-Path $NdkRoot 'toolchains/llvm/prebuilt/windows-x86_64'
$clang = Join-Path $prebuilt 'bin/clang.exe'
$sysroot = Join-Path $prebuilt 'sysroot'
if (!(Test-Path -LiteralPath $clang)) { throw "NDK clang not found: $clang" }

$resourceParent = Join-Path $prebuilt 'lib/clang'
$resource = Get-ChildItem -LiteralPath $resourceParent -Directory |
  Sort-Object Name -Descending | Select-Object -First 1
if (!$resource) { throw "NDK clang resource directory not found: $resourceParent" }

$out = Join-Path $repo 'build/y2q-4.19.113-chyc1/bin'
$embed = Join-Path $repo 'build/embed'
New-Item -ItemType Directory -Force -Path $out, $embed | Out-Null

$common = @(
  '--target=aarch64-linux-android35', "--sysroot=$sysroot",
  '-resource-dir', $resource.FullName, '-rtlib=compiler-rt', '-unwindlib=none',
  '-O2', '-g0', '-Wall', '-Wextra', '-Isrc',
  '-include', 'tools/target_select_y2q_chyc1.h'
)
$pieLink = @(
  '-fuse-ld=lld',
  "-Wl,-rpath-link,$sysroot/usr/lib/aarch64-linux-android/35",
  "-L$sysroot/usr/lib/aarch64-linux-android/35",
  "-L$sysroot/usr/lib/aarch64-linux-android",
  '-Wl,-dynamic-linker,/system/bin/linker64'
)

Push-Location $repo
try {
  & $clang @common -fPIE -pie src/su_daemon.c @pieLink `
    -o (Join-Path $embed 'su_daemon_aarch64_pie')
  if ($LASTEXITCODE -ne 0) { throw "su_daemon compile failed: $LASTEXITCODE" }

  $sources = @(
    'src/main.c', 'src/util.c', 'src/slide.c', 'src/fops.c', 'src/pipe.c',
    'src/root.c', 'src/preload.c', 'src/su_blob.S', 'src/wallpaper_blob.S'
  )
  & $clang @common -Wno-unused-parameter -Wno-sign-compare `
    -Wno-unused-function -fPIC @sources -shared -pthread -fuse-ld=lld `
    -o (Join-Path $out 'preload.so')
  if ($LASTEXITCODE -ne 0) { throw "preload compile failed: $LASTEXITCODE" }

  Get-FileHash -LiteralPath (Join-Path $out 'preload.so') -Algorithm SHA256
} finally {
  Pop-Location
}
