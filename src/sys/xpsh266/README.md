# xpsh266: the Dell Dimension XPS H266

A Pentium II 266 (Klamath, on Slot 1) on Intel's 440FX PCIset: the 82441FX PCI and Memory Controller with its
82442FX data path, and the 82371SB PIIX3. A National PC87307 Super I/O holds the keyboard controller and the
RTC. The board has four 72-pin EDO SIMM sockets in two banks, two IDE
channels, a floppy interface, two serial ports, a parallel port, PS/2, two USB ports, a Yamaha YMF715 audio chip
and four PCI slots ([XPSHJMP]). The mode is `lle`: the machine runs Dell's own firmware, which the user gives.

```sh
cmake -S . -B build-xpsh -G Ninja -DXSPE_MACHINE=xpsh266 && cmake --build build-xpsh
build-xpsh/kit.xpsh266.pentium2.lle --headless --bios BIOS.BIN DISK.IMG
```

`--bios` is the flash: an image of all 256 KiB, or an update of fewer bytes (Dell's A03 is 232 KiB) at the flash's
start. An update's four records name no address: they go to the flash at 10000h, 0, 30000h and 20000h (`cpu.lisp`,
"The update's order", *our reading from runs*). The top record holds the boot block. `IMAGE` is the
primary master's disk (`--hda`); `--hdb` to `--hdd` and `--cdrom` are the other IDE units. `-m` chooses the SIMMs
from the board's table: 8, 16, 24, 32, 40, 48, 64 (the default), 72, 80, 96 or 128 MiB. Where the table gives two
fits for one size (16, 32, 64 MiB), `-m` takes the first. `--log 2` gives each port that no device answers, one
time, and the trail of POST codes. `--log 3` also gives each IDE command with its task file.

## The run

With Dell's A03 update and FreeDOS 1.4's USB image (`FD14LITE.img`) as `--hda`, the POST finishes. It says
"NVRAM Checksum Error, NVRAM Cleared", "CMOS Checksum Invalid" (the CMOS starts empty) and "Floppy Disk
Controller Failure" (the FDC is a gap), and waits for a key. With `--control`, `run 900`, `key esc`, `run 1500`,
the BIOS boots the disk and FreeDOS's installer asks for its language at frame 2400.

Nothing of the firmware goes into git: the BIOS image, its update program and the option ROM of the VGA stay on
the user's machine.

## Files

| File | What |
| --- | --- |
| `params.lisp` | The clocks (266 MHz, a 66 MHz bus) and the wide space |
| `mem.lisp` | The SIMM rows and the 82441FX's address translation, the DRBs, PAM, SMRAM, the holes, A20, the flash |
| `pmc.lisp` | The 82441FX's configuration space (00:00.0), and the byte registers the functions share |
| `piix3.lisp` | The PIIX3's functions: the ISA bridge (00:07.0), IDE (00:07.1), USB (00:07.2); APMC's SMI |
| `legacy.lisp` | The 8259 pair, ELCR, the 8254, port 61h, the 8237 pair, POST codes, APM, CF9h, port 92h, the i8042 |
| `sio.lisp` | The PC87307: its configuration registers, its RTC and banks, its KBC, GPIO (GPIO15 drives SMI#) and power management |
| `ide.lisp` | The two IDE channels (src/dev/storage/ata) and the media |
| `vgacard.lisp` | A PCI VGA card: the std VGA and its option ROM |
| `board.lisp` | The physical map, the ports, PCI configuration, the timers, the reset |
| `cpu.lisp` | The CPU's hooks, interrupts and SMIs, the update's order, the run loop |

## The memory

The 82441FX's rows are the SIMMs' sides: bank 0 is rows 0 and 1, bank 1 rows 2 and 3. Each SIMM is built of DRAMs
of one geometry (`mem.lisp`). The DRAMs see the multiplexed address of [440FX] Table 6, so an address line that a
DRAM does not decode aliases. The BIOS's sizing ([440FX] 4.3.4, Table 8) then finds each row's size, as on the
board. Table 8's entry for 11 x 11 at +0200_0000h reads 04h, and the algorithm gives 03h there: the entry is a
misprint (*our reading*).

## Gaps

These are not described. Each is said when the program reaches it, or counted:

- The PC87307's FDC, UARTs and parallel port, and its power management's gating (FER1, FER2). Their ports read
  all ones. Port 92h is on the board as a Super I/O's would be (*unverified*).
- The YMF715 audio chip.
- The PIIX3's bus master IDE DMA, the UHCI's registers, and the SMI sources other than APMC.
- Parity and ECC: the SIMMs have no parity bits, and no error is logged.
- The board's own VGA card: the std VGA stands in its slot (00:0D.0).
- EBL_CR_POWERON's ratio field: the manuals at hand do not give its encoding. The MSR reads 0.
- The wiring of the PC87307's GPIO pins: GPIO15 drives SMI# (*unverified*, from what the BIOS does); the
  other inputs read 1.
- No NMI source: a HLT with IF clear and no SMI pending stops the run, with a message.
- INIT resets the whole CPU, its MTRRs too (*unverified*: [SDM3] keeps them).

<!-- modes -->
Modes: `lle` (`-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--bios FILE` | none: refused | the flash's contents (Dell's BIOS: the whole 256 KiB, or the update's 232 KiB) |
| `--hda FILE` .. `--hdd FILE` | none | a hard disk's image, read-only, its writes in its overlay `IMAGE.xov` (`docs/run.md`, "Disks"): `--hda`, `--hdb` primary IDE master/slave, `--hdc`, `--hdd` secondary |
| `--hda-rw FILE` .. `--hdd-rw FILE` | none | the same, the image written in place: no overlay |
| `--commit [NAME]` | none | commit the disks' overlays (`IMAGE.xov`) into their images before the run starts: all, or the one `NAME` names |
| `--cdrom FILE` | none | the CD-ROM's image (an ISO): an ATAPI drive, the secondary channel's master |
| `--vgabios FILE` | QEMU's `vgabios-stdvga.bin` | the VGA card's option ROM |
| `-m SIZE` | 64 MiB | the DRAM, one of the board's: 8, 16, 24, 32, 40, 48, 64, 72, 80, 96 or 128 MiB |
