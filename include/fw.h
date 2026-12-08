/*
 * fw.h -- base types and helpers shared by the firmware and its libraries.
 *
 * Included first by every unit of the firmware, libzb and libdrv. It
 * provides:
 *
 *   - the SDK's fixed-width integer types (u8 .. u32, s8 .. s32), bool with
 *     TRUE/FALSE, and the status types status_t and nv_sts_t with SUCCESS
 *     (proj/common/types.h, proj/drivers/drv_nv.h);
 *   - startup_state_e, what drv_platform_init returns (proj/drivers/drv_hw.h);
 *   - declarations of a few functions defined in the SDK's flash driver,
 *     watchdog and startup code;
 *   - RAM_CODE(f), which places a function in RAM, and the likely/unlikely
 *     branch hints.
 *
 * Functions are declared here as ordinary C prototypes, so the linker
 * resolves each against its real symbol. A function must never be declared
 * as an absolute address instead: ld treats an untyped absolute as ARM code
 * and emits an interworking veneer, which this Thumb-only core cannot run.
 */

/*
 * Copyright (c) 2021, Telink Semiconductor (Shanghai) Co., Ltd. ("TELINK")
 *   (the Telink Zigbee SDK's proj/common/types.h, proj/drivers/drv_nv.h,
 *   proj/drivers/drv_hw.h and platform/chip_8258/flash.h, whose declarations
 *   this file restates)
 * Copyright (C) 2026 The tc32-common authors.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#ifndef FW_H
#define FW_H

typedef unsigned char  u8;
typedef signed char    s8;
typedef unsigned short u16;
typedef signed short   s16;
typedef unsigned int   u32;

/*
 * Two status types, so that a function returning one says so.
 *
 * status_t is exactly proj/common/types.h's `typedef u8 status_t'.
 *
 * nv_sts_t is an enum in proj/drivers/drv_nv.h, one byte wide only because
 * the build passes -fshort-enums. As u8 it has the right width but is not
 * the same type: an enum would reject an arbitrary integer where this will
 * not. The values are produced by the NV layer and passed straight back to
 * callers; anyone who starts comparing them against NV_SUCC and friends
 * should keep the difference in mind.
 */
typedef u8 status_t;
typedef u8 nv_sts_t;

/*
 * The SDK's bool is a typedef of u8, not C99 _Bool (proj/common/types.h),
 * and the difference is visible in generated code. TRUE is (!FALSE), as the
 * SDK spells it.
 */
typedef u8 bool;
#ifndef FALSE
#define FALSE  0
#endif
#ifndef TRUE
#define TRUE   (!FALSE)
#endif

/* The generic success status (proj/common/types.h). */
#define SUCCESS                   0x00

/*
 * What drv_platform_init returns and user_init takes: whether this boot came
 * out of deep sleep with RAM retained (proj/drivers/drv_hw.h).
 */
typedef enum {
	SYSTEM_RETENTION_NONE = 0,
	SYSTEM_RETENTION_EN   = 1,
} startup_state_e;
typedef int            s32;

/*
 * Functions that run from RAM. RAM_CODE(f) puts f in its own `.ram_code.<f>'
 * section, as -ffunction-sections does for .text; the linker script gathers
 * `.ram_code*' into RAM. The SDK's _attribute_ram_code_ names `.ram_code'
 * itself, which merges every RAM function of a unit into one section; the
 * placement and the code are the same either way.
 */
#define RAM_CODE(f)     __attribute__((section(".ram_code." #f)))

/*
 * Branch-placement hints: they change no behaviour, only which arm of a test
 * GCC lays out in line.
 */
#define likely(x)       __builtin_expect((x), 1)
#define unlikely(x)     __builtin_expect((x), 0)

/* ---- the flash controller (MSPI) -------------------------------------- */

/*
 * Issue one flash command and read the response into RAM.
 * cmd     command byte
 * addr    24-bit flash address, sent big-endian when addr_en
 * addr_en send the address phase
 * dummy   dummy byte count after the address
 * buf/len destination
 *
 * These five MSPI prototypes predate the SDK's platform/chip_8258/flash.c,
 * which now defines the functions and is the reference: there,
 * flash_mspi_write_ram has no `dummy' parameter, and the three helpers are
 * static. No unit calls them through this header.
 */
void flash_mspi_read_ram(s8 cmd, u32 addr, s8 addr_en, s8 dummy,
                         u8 *buf, u32 len);

/* The same, writing len bytes from buf after the address phase. */
void flash_mspi_write_ram(s8 cmd, u32 addr, s8 addr_en, s8 dummy,
                          u8 *buf, u32 len);

void flash_send_cmd(s8 cmd);
void flash_send_addr(u32 addr);
void flash_wait_done(void);

/* ---- the flash driver and the watchdog -------------------------------- */

/*
 * Erase one 4 KB flash sector (platform/chip_8258/flash.c; flash_read_page
 * is declared in libdrv's sdk_flash.h).
 */
void flash_erase_sector(u32 addr);

/*
 * Kick the watchdog: write FLD_TMR_STA_WD (8) into reg_tmr_sta (0x800623).
 * The flash driver calls it before every write and every erase, the
 * operations slow enough to trip the 600 ms watchdog main sets up, and main
 * calls it in its loop (proj/drivers/drv_hw.h).
 */
void drv_wd_clear(void);

/*
 * Write len bytes to flash (platform/chip_8258/flash.c); flash_write,
 * flash_read and flash_erase are proj/drivers/drv_flash.c's, declared in
 * sdk_drv_flash.h. flash_read_jedec_id has no definition in the tree.
 */
void flash_write_page(u32 addr, u32 len, u8 *buf);
u32  flash_read_jedec_id(void);

/*
 * The RAM-resident suspend step of the startup code
 * (platform/boot/8258/cstartup_8258.S), which pm.c's sleep_start calls.
 */
void start_suspend(void);

#endif /* FW_H */
