<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/q35: Generic Q35 machine

A PC as QEMU's `q35` machine type models it ([QEMU-Q35], QEMU 11.1.2): the Intel Q35 MCH and
the ICH9 south bridge, one x86-64 CPU (QEMU's default model `qemu64`: `src/isa/i386` with its
system level, the `i386-sys` switch, and `src/isa/x86` for 64-bit mode, the `x86-sys` switch), and a firmware image the user gives (SeaBIOS, or OVMF with `--ovmf`). It is a full
system: the only mode is `lle`. QEMU is a reference to run and compare with; no QEMU code is
copied.

## State

Work in progress (branch `q35`). SeaBIOS rel-1.17.0 (QEMU 11.1.2's `bios-256k.bin`) runs POST:
fw_cfg with DMA, PCI enumeration, PAM, SMM relocation and its 32-bit calls through SMM, the PM
timer, the VGA BIOS (text mode, then VBE), the AHCI DVD and the PS/2 keyboard. It boots an ISO
(`wattOS-R13.iso`: ISOLINUX sets VBE mode 112h). The ACPI tables come from `acpi.lisp` (the shared
library src/lib/acpi) through `etc/acpi/tables` and `etc/table-loader`. The wattOS kernel (Linux
6.1, amd64; serial console with a pad script) runs about 35 billion instructions in 64-bit mode
through ACPI, the HPET and the I/O APIC set-up, then panics in its timer check: the IDT gate of
vector 30h reads 0 (the open item; the kernel's interrupt gates are not in its IDT page).
OVMF (QEMU 11.1.2's `edk2-x86_64-code.fd` and a vars copy, `--ovmf`) boots to the UEFI shell.
Visopsys 0.92 finds its AHCI DVD and stops at a READ (12) whose byte count limit is 0 (it puts
the limit in the FIS's expansion bytes; an ATAPI device aborts such a PIO command).

| Part | Where | State |
| --- | --- | --- |
| CPU system level: real-address and protected mode, segments, paging (32-bit, PAE, NX), IDT, call gates, task switches (16- and 32-bit TSS), virtual-8086 mode, the I/O permission bit map, MSRs, CPUID, TSC, SMM | `src/isa/i386/sys.lisp`, `paging.lisp`, `sysforms.lisp` | runs SeaBIOS and the Visopsys 0.92 kernel; q35_pm86 checks call gates, a 16-bit TSS and virtual-8086 mode against QEMU; no VME or PVI |
| IA-32e mode: EFER, 4-level paging, the 64-bit IDT and IST, SYSCALL/SYSRET, SWAPGS, FS/GS bases, compatibility mode, CR8, qemu64's CPUID ([QEMU-CPU]) | `src/isa/i386/long.lisp`, `src/isa/x86/sysforms.lisp`, `bus.lisp` | 64-bit mode runs on the x86 guest, the other modes on the i386 guest, the registers moved across at a change; no SYSCALL from compatibility mode, I/O bitmap, 1 GiB pages or LA57; SMM keeps the IA-32 save map, the 64-bit state aside |
| RAM, the BIOS ROM, PAM shadowing, SMRAM, A20, the memory map | `mem.lisp` | done for SeaBIOS |
| PCI host: CF8h/CFCh and ECAM at B0000000h; MCH 00:00.0, LPC 00:1F.0, SMBus 00:1F.3 | `board.lisp`, `chipset.lisp` | done for SeaBIOS |
| Legacy devices: 8259 pair, 8254, RTC/CMOS, port 92h, CF9h reset, 16550 COM1, debugcon 402h, APM B2h/B3h, ACPI PM | `src/dev/*`, `legacy.lisp`, `apic.lisp` | done for SeaBIOS |
| I/O APIC, local APIC, HPET | `src/dev/irq/ioapic`, `src/dev/irq/lapic`, `src/dev/timer/hpet`, `apic.lisp` | written; SeaBIOS uses the PIC |
| fw_cfg (signature, ID, file directory, e820, boot order, DMA) | `src/dev/misc/fwcfg`, `fwcfg.lisp` | done; no ACPI tables |
| AHCI + ATAPI, std VGA, i8042 + PS/2 | `sata.lisp`, `stdvga.lisp`, `i8042.lisp`, `show.lisp` (the device agent's) | listed |
| OVMF's flash: the code as the BIOS image, the variable store a CFI flash below it ([QEMU-PFLASH]) | `src/dev/storage/pflash`, `mem.lisp`, `main.lisp` | the flash's commands (program, block erase, status); its writes stay for the run, the file is not written; no write-to-buffer |

## Running

```
kit --no-gpu --bios FILE [-m SIZE] [IMAGE]
```

- `--bios FILE`: the BIOS image (SeaBIOS `bios-256k.bin`). It is mapped at the top of 4 GiB, and
  its last 128 KiB below 1 MiB (E0000h-FFFFFh) through PAM.
- `--ovmf CODE VARS`: OVMF's code and its variable store (QEMU's `edk2-x86_64-code.fd` and
  `edk2-i386-vars.fd`, or a copy). Keep them out of git. The store's writes stay for the run.
- The media are QEMU's shorthands (docs/run.md, "Shorthands"), on ICH9's AHCI (`sata.lisp`):
  `--hda` .. `--hdf` its ports 0-5, QEMU's drive indices 0-5 as its q35 places `-hda` .. `-hdd`;
  `--hdg` .. `--hdz` on four more ICH9 AHCIs at 00:04.0-00:07.0, each there only with a disk (QEMU
  leaves those indices without a device). A disk's image is never written: its writes go to a
  write overlay (`src/dev/storage/blk`) and last the run. `--cdrom`, or IMAGE, is the ATAPI drive on port
  2, so not with `--hdc`. `--vgabios FILE` is the std VGA's option ROM (default: QEMU's
  `vgabios-stdvga.bin` in `/usr/local/share/qemu`, else `/usr/share/qemu`).
- The serial port (COM1) and debugcon (port 402h) write to the console.
- No firmware, BIOS, ISO or disk image goes into git.

<!-- modes -->
Modes: `lle` (`-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--bios FILE` | none: refused | the BIOS image (SeaBIOS's `bios-256k.bin`), at the top of 4 GiB and its last 128 KiB below 1 MiB |
| `--ovmf CODE VARS` | none | OVMF's code, at the top of 4 GiB as `--bios`, and its variable store, a flash below it |
| `--hda FILE` .. `--hdz FILE` | none | a hard disk's image, raw or Android sparse, its writes in its overlay `IMAGE.xov` (`docs/run.md`, "Disks") |
| `--hda-rw FILE` .. `--hdz-rw FILE` | none | the same, the image written in place: no overlay |
| `--commit [NAME]` | none | commit the disks' overlays (`IMAGE.xov`) into their images before the run starts: all, or the one `NAME` names |
| `--cdrom FILE` | IMAGE, else none | the CD-ROM's image (an ISO): the ATAPI drive on AHCI port 2 |
| `--vgabios FILE` | QEMU's `vgabios-stdvga.bin` | the std VGA's option ROM |
| `-m SIZE` | 128 MiB | the RAM, 16 MiB to 126 GiB (MiB, or a M, G or T suffix): below 4 GiB up to 2816 MiB, else 2 GiB below 4 GiB and the rest from 4 GiB, as QEMU 11.1.2's q35 splits it |

## The attach interface (for devices added to this machine)

The board (`board.lisp`, loaded last of the machine's files) makes its decode from what each
device declares. A device declares itself in a **glue file** in `src/sys/q35`. Add that file to
`files.cmake` before `board.lisp`, at the line marked `;; devices`. The device's own model is
generic and goes in `src/dev/<device>`. Add it to `XSPE_MACHINE_DEVICE_AREAS` in
`machine.cmake`. The board knows nothing of a device except through the names below. The board
calls each hook by name, so there is no dispatch on type at run time.

### Physical memory and DMA

- Guest RAM is the core's **wide space** at its physical address: below `*ram-top*` (at most
  2 GiB when RAM is 2816 MiB or more) and from 4 GiB below `*ram-high*`. A device that does
  DMA reaches the wide space below `(ram-end)` (`wmem-read`, `wmem-write`), as
  `ahci-set-high-memory` and `fwcfg-set-wide-memory` take it. The flat space holds the staging
  area only (the firmware image, fw_cfg's items, the VGA's memory).
- Limits: RAM's top at most 128 GiB (126 GiB of `-m`), because the wide space keeps each RAM
  page's version at 192 GiB and the disks' write overlays from 256 GiB (`params.lisp`,
  `sata.lisp`). The host gives a page memory when the guest first touches it.
- `(q35-phys-read pa size)` / `(q35-phys-write pa size v)`: a physical access through the
  whole map (RAM, ROM, MMIO). Use it for a DMA that can hit MMIO.

### A PCI function on bus 0

```lisp
(define-q35-pci NAME :dev D :fn F &key :io :mmio :tick :rom :vga)
```

The glue defines these functions:

| Function | When | What |
| --- | --- | --- |
| `(NAME-reset)` | always | power-on state; the board calls it at boot and at CF9h reset |
| `(NAME-cfg-read off)` -> u32 | always | the dword at byte offset OFF (0-FFFh, aligned) |
| `(NAME-cfg-write off v mask)` | always | the dword at OFF written V in the byte lanes MASK (`dev-lane-mask`) |
| `(NAME-line)` -> 0/1 | always | its INTx level now (0 for none) |
| `(NAME-mmio-p pa)` -> T/NIL | `:mmio t` | PA is in one of its enabled memory BARs |
| `(NAME-mmio-read pa size)` -> u32, `(NAME-mmio-write pa size v)` | `:mmio t` | SIZE 1, 2 or 4 |
| `(NAME-io-p port)`, `(NAME-io-read port size)`, `(NAME-io-write port size v)` | `:io t` | its enabled I/O BARs |
| `(NAME-rom-read off)` -> u8, `(NAME-rom-size)` | `:rom t` | its option ROM and its size (a power of 2); the board maps it at the expansion ROM BAR (30h) while that BAR's enable and memory space are on |
| `(NAME-tick cycles)` | `:tick t` | called after each run slice with the CPU cycles it took |
| `(NAME-vga-read off size)`, `(NAME-vga-write off size v)` | `:vga t` | the legacy window A0000h-BFFFFh (OFF from A0000h) |

Use `src/dev/bus/pci`'s `pci-cfg` (cfg.lisp) for the type 0 header and `pci-irq` for MSI. The board
reads the BARs only through `NAME-mmio-p` and `NAME-io-p`. Each function decides its own decode.

**INTx.** The board reads `NAME-line` after each access to the function and after each tick. It
routes pin P (from the header's Interrupt Pin) of device D to PIRQ[(D + P - 1) mod 4] (A-D). It
does the same for D 31 and 29, through the chipset's D31IR/D29IR registers, which SeaBIOS
programs. PIRQ A-H go to the 8259s through LPC 60h-63h and 68h-6Bh, and to I/O APIC inputs 16-23.

**MSI.** The board drains the `src/dev/bus/pci` message queue (`pci-msg-count`, `pci-msg-address`,
`pci-msg-data`, `pci-msg-consume`) after each access and tick. It sends the messages to the
local APIC (address FEExxxxxh).

### Legacy I/O ports and fixed MMIO

```lisp
(define-q35-ports NAME (LO HI) ...)    ; NAME-port-read (port size) -> u32, NAME-port-write (port size v)
(define-q35-mmio NAME BASE SIZE)       ; NAME-mmio-read (off size) -> u32, NAME-mmio-write (off size v)
```

A port or MMIO device that keeps state declares `(define-q35-reset NAME)` and defines
`(NAME-reset)`; the board calls it at power-on and at each reset.

A port range given twice is an error when the board is made. The board keeps these ranges:
00h-1Fh (DMA), 20h-21h, 40h-43h, 61h (port B: PIT gate 2, speaker), 70h-71h, 80h, 92h,
A0h-A1h, B2h-B3h, C0h-DFh, 3F8h-3FFh, 402h, 4D0h-4D1h, 510h-51Bh, CF8h-CFFh, the ACPI PM block
(PMBASE), and the SMBus block.

- **i8042** (60h and 64h, IRQ 1 and 12): `i8042.lisp` over `src/dev/input/ps2`.
- **VGA**: declare the function with `:vga t` and add the ports
  `(define-q35-ports vga (#x3B0 #x3DF))`. The board sends A0000h-BFFFFh to `NAME-vga-read` and
  `NAME-vga-write`. Then SMRAM (SMRAMC at MCH 9Dh, D_OPEN) does not take the window; SMM is not
  described. The option ROM comes through `:rom t` (expansion ROM BAR) or fw_cfg
  (`genroms/`); SeaBIOS takes either.
- **USB HID**: a PCI function (UHCI or xHCI) as above. Its DMA uses the wide space.

### Interrupt lines

- `(q35-isa-irq n level)`: ISA IRQ N (0-15) to the 8259 pair and I/O APIC input N. IRQ 0 is also
  input 2, as the MADT's override in QEMU says *unverified*.
- `(q35-gsi n level)`: I/O APIC input N (0-23) only.
- A level stays until the device lowers it. An edge device raises and lowers it.

## The memory map (QEMU 11.1.2 `info mtree -f`, `-m 128`)

| Range | What |
| --- | --- |
| 0 - 9FFFFh | RAM |
| A0000h - BFFFFh | VGA legacy window (or RAM through SMRAM, not described) |
| C0000h - FFFFFh | PAM 0-6 (MCH 90h-96h): ROM, RAM or both, by 16 KiB (64 KiB for F0000h) |
| 100000h - RAM top | RAM |
| B0000000h - BFFFFFFFh | PCIe ECAM (PCIEXBAR, MCH 60h) |
| FEC00000h | I/O APIC |
| FED00000h | HPET |
| FED1C000h | ICH9 RCRB (RCBA, LPC F0h), 16 KiB |
| FEE00000h | local APIC |
| FFFC0000h - FFFFFFFFh | the BIOS (256 KiB for SeaBIOS) |

## Sources

[QEMU-Q35] (QEMU 11.1.2 documentation and runs), [QEMU-FWCFG] (docs/specs/fw_cfg),
[ICH9] (Intel I/O Controller Hub 9 datasheet), [Q35] (Intel 3 Series Express Chipset
datasheet), [SDM3] (Intel SDM Vol. 3, 325384-093US). See `docs/refs.md`.
