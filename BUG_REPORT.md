# Bug Report: Compilation and Linker Errors in SushiKernel (motorola_bangkk)

## Overview
While attempting to compile `android_kernel_motorola_bangkk` (branch `lineage-23-2`) with an LLVM/Clang toolchain (Azure Clang / Proton Clang) for GKI compatibility, several upstream source errors were encountered that prevent successful compilation and linking. 

This report details the issues found, the root causes, and the temporary workarounds applied to successfully build the kernel.

## 1. Undefined Reference to `cass_best_cpu` (CASS Scheduler)
**Location**: `kernel/sched/walt/qc_vas.c`
**Issue**: When the kernel is compiled without `CONFIG_SCHED_CASS` (or when CASS is heavily modified in other parts of the scheduler), the `qc_vas.c` file references `cass_best_cpu`, which causes an `undefined reference` during the `ld.lld` linking phase for `vmlinux`.

**Error Log**:
```
ld.lld: error: undefined symbol: cass_best_cpu
>>> referenced by qc_vas.c
>>>               kernel/sched/walt/qc_vas.o:(...)
```

**Workaround Applied**:
To bypass the linker error, we temporarily patched `qc_vas.c` to fallback to `prev_cpu` instead of invoking `cass_best_cpu`:
```c
// Before
new_cpu = cass_best_cpu(...);

// After (Workaround)
new_cpu = prev_cpu; // cass_best_cpu(...);
```
**Suggested Fix**: Wrap the CASS references in `qc_vas.c` with `#ifdef CONFIG_SCHED_CASS` or ensure `cass_best_cpu` has a dummy stub when the feature is disabled.

## 2. Invalid TRACE_INCLUDE_PATH Definitions
**Locations**:
- `kernel/sched/walt/trace.h`
- `techpack/datarmnet/core/dfc.h`
- `techpack/datarmnet/core/rmnet_trace.h`
- `techpack/datarmnet/core/wda.h`

**Issue**: The TRACE macro uses `#define TRACE_INCLUDE_PATH .` to resolve trace headers. This behavior is unsupported or broken in modern Clang/LLVM toolchains used for GKI builds, resulting in `No such file or directory` errors during compilation of trace events.

**Error Log**:
```
kernel/sched/walt/trace.h: fatal error: ./trace.h: No such file or directory
#include TRACE_INCLUDE(TRACE_INCLUDE_FILE)
```

**Workaround Applied**:
Replaced the dot (`.`) with the explicit relative path to the header files.
```c
// kernel/sched/walt/trace.h
#define TRACE_INCLUDE_PATH ../../kernel/sched/walt

// techpack/datarmnet/core/*.h
#define TRACE_INCLUDE_PATH ../../techpack/datarmnet/core
```
**Suggested Fix**: Update the `TRACE_INCLUDE_PATH` definitions in the source tree to use the full relative paths as shown in the workaround, ensuring compatibility with all LLVM toolchains.

## 3. VDSO32 Cross-Compilation Error on 64-bit Toolchains
**Location**: `arch/arm64/kernel/vdso32`
**Issue**: When using a pure 64-bit Clang toolchain (like Azure Clang) to compile a 64-bit GKI kernel, the build system attempts to compile the 32-bit `vdso32` compat library using the 64-bit compiler, which triggers an `unable to create target` error for `armv7`.

**Error Log**:
```
clang: error: unable to create target: 'No available targets are compatible with triple "arm-linux-gnueabi"'
make[2]: *** [arch/arm64/kernel/vdso32/vgettimeofday.o] Error 1
```

**Workaround Applied**:
We disabled `CONFIG_COMPAT_VDSO` in the kernel configuration before compilation to prevent the build system from attempting to build the 32-bit VDSO library.
```bash
scripts/config --disable CONFIG_COMPAT_VDSO
```
**Suggested Fix**: Make `CONFIG_COMPAT_VDSO` optional or add logic in `arch/arm64/Makefile` to safely skip `vdso32` if the active `CROSS_COMPILE_ARM32` toolchain is not valid or if the compiler doesn't support the 32-bit target triple natively.
