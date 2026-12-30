# SM-G986U1 CHYC1 GhostLock port status

## Result

A CHYC1-specific profile draft has been extracted from the supplied `boot.img.lz4`. It is **research-only** and has a compile-time opt-in guard. It is not a usable temporary-root package yet.

Device evidence supplied by the owner:

- Model: `SM-G986U1`
- Build / bootloader: `G986U1UESCHYC1`
- Kernel: `4.19.113-27095354`
- Security patch: `2025-03-01`

The compressed image SHA-256 is `3BCCE9B1A2DA128FA7E46EDB6DB6DB377BD13BC44FAC36F68FB36B535E0FB7CC`. The image decompresses to a 64 MiB Android boot v2 image. Its kernel banner is dated 5 March 2025 and the reconstructed ELF has 145,436 symbols.

The `boot.img.lz4` member of the full AP archive has the same compressed SHA-256 and decompresses byte-for-byte to that same 64 MiB image.

## Confirmed from the CHYC1 image

- Kernel text base: `0xffffff8008080000`; the embedded config selects arm64 VA39.
- Core S20 Ultra symbol offsets carry over closely. For example: `init_task=0x2baf9c0`, `root_task_group=0x3191c00`, `init_mm=0x2be4350`, `init_cred=0x245d0d0`.
- The task anchors checked from CHYC1 relocations and data match the S20 Ultra 4.19 layout: `usage=0x68`, `prio=0xac`, `normal_prio=0xb4`, `sched_task_group=0x3d8`, `tasks=0x540`, `mm=0x590`, `active_mm=0x598`, credentials at `0x7f0/0x7f8`, and `comm=0x800`.
- Disassembly confirms the PI mutex fields (`pi_lock=0x8c8`, `pi_waiters=0x8e0`, `pi_top_task=0x8f0`, `pi_blocked_on=0x8f8`), `mm_struct` size `0x3d0`, and the pipe offsets used by the profile.
- The futex waiter and multicast setsockopt copy geometry match the reference: `do_futex` frame `0x1e0`, waiter at `sp+0xc0`, and a `0x108` byte multicast copy at `sp+0x20`.
- The exact setsockopt call path includes two `jopp_springboard_blr_x8` veneers; each pushes `0x10` bytes. Including both veneers gives a total depth of `0x250`, so the multicast buffer begins at `SP0-0x230` and the `0xa0` waiter offset is consistent with CHYC1 disassembly.
- The CHYC1 scheduler disassembly confirms `sched_setattr()` calls `__sched_setscheduler(..., user=1, pi=1)`, whose successful path calls `rt_mutex_adjust_pi()`. The nice-19 setting is intended to make the target priority change explicit; this does not identify where the earlier panic occurred.
- The CHYC1 random table has the `boot_id` entry at `random_table+0x100`; its data slot is at image offset `0x2c4d998`. The boot ID name string is at `0x218e937`. `loggers=0x2ba5dd0` and `nfulnl_logger=0x2ba5ea8` retain the `0xd8` relationship.
- The slide mirror candidate at image offset `0x04070000` is inside CHYC1 `.bss`; a static scan found no symbol, ADR/ADRP reference, or relocation for that page. It remains unverified at runtime.
- The full CHYC1 AP archive contains three base DTBs (Kona v1, v2, and v2.1) and 15 DTBO entries. Their stock `/memory/reg` values are zero placeholders, so this archive does not establish the bootloader-populated physical memory map or `memstart_addr`.

One address in the original Ultra profile appears off by `0x10`: its `ASHMEM_MISC_FOPS_OFF` names the `ashmem_misc` base, while the relocation to `ashmem_fops` is at `ashmem_misc+0x10`. The CHYC1 draft uses the actual slot at `0x2ce51e8`.

## Remaining blockers

1. The upstream project’s [open problem](https://github.com/thedavidweng/ghostlock-z3q/blob/main/docs/OPEN_PROBLEM.md) still marks the 16-byte kernel read primitive as unverified. Without that read, the chain cannot establish the kernel state needed for root.
2. The MCAST stamp geometry is statically aligned in the CHYC1 disassembly: the futex waiter is at `SP0-0x190`, and the `group_source_req` local buffer starts at `SP0-0x230`, placing the waiter at buffer offset `0xa0`. The first live scheduler fire still ended in a kernel panic before CFI. The cause is not proven; possible stack contents or the PI-walk assumptions need further validation. The route is disabled by default pending that diagnosis.
3. `P0_KERNEL_PHYS_LOAD` is copied from the G988U target and has not been established for this G986U1. The stock DTBs contain zeroed `/memory/reg` placeholders, and the shell user cannot read `/proc/cmdline`, `/proc/iomem`, or `/sys/firmware/devicetree` on the device; `ro.boot.memstart_addr` is empty. The final pipe/direct-map root stage still depends on device-specific physical-map and `memstart_addr` evidence. The CFI diagnostic path now uses slid canonical image addresses for its ashmem fops reads and restoration.
4. `prepare_good_kernel_page()` still relies on KernelSnitch to locate a controlled kernel page. The old VA39 scan start was `0xffffff8000000000` (the vmalloc/image region), while the direct map begins at `0xffffffc000000000`; the old negative scan did not test direct-map candidates. This branch corrects the start and solver range, but the collision/hash model remains unverified on the target.
5. The default build runs the KASLR timing oracle only, then stops before the unverified waiter and CFI routes. `GHOSTLOCK_RUN_UNVERIFIED_ROUTE=1` bypasses that guard and must not be set on CHYC1 until the MCAST route is replaced. The model/bootloader guard still requires exact `SM-G986U1` / `G986U1UESCHYC1` properties.
6. One unverified candidate was run on the verified target. Its log shows the `0x400000` oracle result, then stops at `slide consumer sched_setattr pre nice=0`, before CFI. After the device returned, `ro.boot.bootreason` reported `kernel_panic`; `/sys/fs/pstore` was not readable to the shell user. The panic cause is unresolved. The current source requests nice `19` for the slide PI adjustment instead of `0`, but the unverified route remains disabled by default and has not been rerun.

So downgrading to CHXL1 would not unblock this port. CHYC1 already gives us the right image for a profile, and the remaining work is exploit-chain research plus target-specific runtime validation.

## Build and safe device check

The guarded oracle-only AArch64 build was rebuilt with Android NDK r30 and its SHA-256 is `F82492746FD1B9C862CF31747CFB36228A5B2232AD1F3C3DD572ACC716A2617F`. On the verified `SM-G986U1` / `G986U1UESCHYC1`, the package hash matched after push, the oracle returned slide `0x400000`, and it reached the expected oracle-only stop marker. The package was run from `/data/local/tmp`; no boot partition was written.

This check validates the target guard, package delivery, and oracle-only path. It does not test the MCAST stamp, CFI, kernel read/write primitive, or root stage. The earlier unverified scheduler fire still has an unresolved kernel-panic cause, so the route remains disabled by default.

