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
- An experimental MCAST waiter route. Its default run stops after CFI checks;
  `GHOSTLOCK_ENABLE_ROOT=1` explicitly opts into the unfinished root stage.
  The source checks the exact model and bootloader before starting.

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

## Why there is no device test

The upstream research still has an unresolved 16-byte kernel read primitive.
The MCAST route and CFI-only diagnostic have not been tested on a G986U1, and
the final root stage still lacks verified G986U1 runtime address-space values.
The kernel configuration has `CONFIG_PANIC_ON_OOPS=y`, so even the diagnostic
can reboot a device. No code from this branch has been run on a phone.

See [the CHYC1 port status](docs/CHYC1-PORT-STATUS.md) for the evidence and
remaining work. The upstream [open problem](docs/OPEN_PROBLEM.md) is G988U
reference research, not evidence of a G986U1 root.

