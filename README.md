# GhostLock y2s: CHYC1 research port

**Status: source research and compile check only. This is not a working temporary-root package.**

This branch records a target profile draft for the Samsung Galaxy S20+ 5G
`SM-G986U1`, build `G986U1UESCHYC1` (Android 13, kernel
`4.19.113-27095354`). It is based on the owner's supplied `boot.img.lz4`.

## What is here

- The GhostLock source snapshot and its S20 Ultra reference material.
- `src/targets/y2q-4.19.113-chyc1/target.h`, with values derived from the
  CHYC1 boot image and unresolved runtime values clearly marked.
- `docs/CHYC1-PORT-STATUS.md`, which records evidence and the blockers.
- A guarded compile-only command for Windows and Android NDK.
- An experimental MCAST waiter route. The default run stops after the KASLR
  timing oracle. Its CHYC1 stack placement is statically aligned, but its
  two live scheduler attempts (nice 0 and nice 19) ended in `kernel_panic` before CFI.
  `GHOSTLOCK_RUN_UNVERIFIED_ROUTE=1` bypasses the safety guard and must not be
  used until that panic is understood. The source checks the exact model and
  bootloader before starting.

The source was adapted from
[`thedavidweng/ghostlock-z3q`](https://github.com/thedavidweng/ghostlock-z3q)
at commit [`a07f523`](https://github.com/thedavidweng/ghostlock-z3q/commit/a07f523e7abad5e73883448ef4487b8f6df57905).
The upstream license is retained.

## Compile check

The profile requires an explicit opt-in because its runtime assumptions have
not been verified. With Android NDK r30 installed:

```powershell
.\tools\build_y2q_chyc1.ps1 -NdkRoot 'C:\path\to\android-ndk-r30' -AllowUnverifiedProfile
```

This compiles the source into the local `build/` directory. It does not install
or run anything on a phone. The generated files are not included in this repo.

On Linux, the equivalent Make target is guarded too:

```sh
make ALLOW_UNVERIFIED_Y2Q_CHYC1=1
```

## Device test status

Two unverified candidate runs reached the KASLR oracle, then stopped at the
`slide consumer sched_setattr pre` log: the first requested nice `0`, the
second nice `19`. After the second run, the S20+ reported
`ro.boot.bootreason=kernel_panic,null`. Pstore was not readable to the shell
user, so the panic cause remains unknown. The route stays disabled by default.

The guarded oracle-only package was also run on the verified S20+ serial. It
matched the model and bootloader guard, returned slide `0x400000`, and stopped
at the expected marker before entering the unverified route. No boot partition
was written. This confirms the diagnostic path only; the MCAST route, CFI,
kernel read/write primitive, and final root stage remain unverified.

See [the CHYC1 port status](docs/CHYC1-PORT-STATUS.md) for the evidence and
remaining work. The upstream [open problem](docs/OPEN_PROBLEM.md) is G988U
reference research, not evidence of a G986U1 root.

