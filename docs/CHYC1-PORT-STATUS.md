# SM-G986U1 CHYC1 GhostLock port status

## Result

A CHYC1-specific profile draft has been extracted from the supplied `boot.img.lz4`. It is **research-only** and has a compile-time opt-in guard. It is not a usable temporary-root package yet.

Device evidence supplied by the owner:

- Model: `SM-G986U1`
- Build / bootloader: `G986U1UESCHYC1`
- Kernel: `4.19.113-27095354`
- Security patch: `2025-03-01`

The compressed image SHA-256 is `3BCCE9B1A2DA128FA7E46EDB6DB6DB377BD13BC44FAC36F68FB36B535E0FB7CC`. The image decompresses to a 64 MiB Android boot v2 image. Its kernel banner is dated 5 March 2025 and the reconstructed ELF has 145,436 symbols.

## Confirmed from the CHYC1 image

- Kernel text base: `0xffffff8008080000`; the embedded config selects arm64 VA39.
- Core S20 Ultra symbol offsets carry over closely. For example: `init_task=0x2baf9c0`, `root_task_group=0x3191c00`, `init_mm=0x2be4350`, `init_cred=0x245d0d0`.
- The task anchors checked from CHYC1 relocations and data match the S20 Ultra 4.19 layout: `usage=0x68`, `prio=0xac`, `normal_prio=0xb4`, `sched_task_group=0x3d8`, `tasks=0x540`, `mm=0x590`, `active_mm=0x598`, credentials at `0x7f0/0x7f8`, and `comm=0x800`.
- Disassembly confirms the PI mutex fields (`pi_lock=0x8c8`, `pi_waiters=0x8e0`, `pi_top_task=0x8f0`, `pi_blocked_on=0x8f8`), `mm_struct` size `0x3d0`, and the pipe offsets used by the profile.
- The futex waiter and multicast setsockopt copy geometry match the reference: `do_futex` frame `0x1e0`, waiter at `sp+0xc0`, and a `0x108` byte multicast copy at `sp+0x20`.
- The CHYC1 random table has the `boot_id` entry at `random_table+0x100`; its data slot is at image offset `0x2c4d998`. The boot ID name string is at `0x218e937`. `loggers=0x2ba5dd0` and `nfulnl_logger=0x2ba5ea8` retain the `0xd8` relationship.

One address in the original Ultra profile appears off by `0x10`: its `ASHMEM_MISC_FOPS_OFF` names the `ashmem_misc` base, while the relocation to `ashmem_fops` is at `ashmem_misc+0x10`. The CHYC1 draft uses the actual slot at `0x2ce51e8`.

## Remaining blockers

1. The upstream project’s [open problem](https://github.com/thedavidweng/ghostlock-z3q/blob/main/docs/OPEN_PROBLEM.md) still marks the 16-byte kernel read primitive as unverified. Without that read, the chain cannot establish the kernel state needed for root.
2. Its docs say the pselect overlay cannot cover the dangling waiter, but the main fops path still calls `do_pselect_fake_lock_route()`; the multicast stamping code is only used in the slide stage. The main path needs a separate port/fix.
3. `P0_KERNEL_PHYS_LOAD` is copied from the G988U target and has not been established for this G986U1. The direct-map/memstart assumptions and the scratch page also need device-specific evidence.
4. The source documents `CONFIG_PANIC_ON_OOPS=y`; an unverified run can reboot the phone. No device run was made.

So downgrading to CHXL1 would not unblock this port. CHYC1 already gives us the right image for a profile, and the remaining work is exploit-chain research plus target-specific runtime validation.

## Build status

The guarded Windows compile check passed with Android NDK r30 / Clang 21. It produced AArch64 `ET_DYN` files: `preload.so` (159,920 bytes, SHA-256 `25447F44273E4C3BACAAFEE4EC2133849168BCE9F003A6D9CA11668E19B0A5B5`) and the embedded `su_daemon` (14,464 bytes). Clang reported one unused-variable warning in `slide.c`.

This confirms source compatibility only. The compiled files remain in the local work area and are not packaged as a device payload because the read primitive, main waiter route, and G986U1 runtime values are unresolved. No code was run on the phone.
