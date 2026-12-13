# src/lib/acpi - ACPI tables and AML, parsed and generated

Package `LIB.ACPI` (uses `CL`, `CORE` and `LIB`), in the static subset of [docs/lisp.md](../../../docs/lisp.md).
The system description tables of [ACPI66] chapter 5.2 and the AML of chapter 20, both ways: read from bytes,
printed as ASL or as a Lisp form, and made from that form, with their lengths and checksums. With them, the table
set that a PC's firmware takes from QEMU over fw_cfg and the script that links it ([QEMU-LOADER]).

It is not an area of every build: `src/files.cmake` keeps its files in `XSPE_ACPI`, as `XSPE_OPUS` is kept. A
machine with ACPI includes `files.cmake` here after `XSPE_LIB`'s files (as `src/os/horizon/files.cmake` includes
the Opus decoder's). The tools of [tools/acpi](../../../tools/acpi) are made from the same files.

Why here: every PC-shaped machine (q35 now; any later x86 or Arm server board) makes the same tables, and the
tools that read real tables are the same code backwards. The tables are data of no one machine, so they belong
beside the other shared formats of `src/lib`, not in `src/sys/q35`. An area of its own (not one more file of
`src/lib`) because it is 16 files, used only by those machines and tools.

Sections and tables are cited from [ACPI66] (Release 6.6, May 2025) and checked in its text; the layouts were
also checked against ACPICA's iasl 20250807 (Tests, below).

## One form, both ways

All the work is done at run time on node arrays, so a machine and a tool share one interpreter:

    text --sx-read--> sx nodes --form-table / form-set--> AML nodes, tables --aml-encode--> bytes
    ASL  --asl-read--> sx nodes (the same: an ASL DefinitionBlock is read as its form)
    bytes --aml-decode--> AML nodes --aml-print-asl--> ASL     (iasl compiles it to the same AML)
                                    --aml-print-lisp / acpi-print-lisp--> the form (acpiasm makes the same bytes)

`define-acpi-form NAME (PARAMS) FORMS` turns forms written in Lisp source into their text, at compile time, and
`NAME` into a function of the parameters: each `($ PARAM)` in the forms is the parameter's value when the
function reads the text. That is how a machine gives values it knows at boot (its RAM size, its CPUs' count, an
address) to fixed tables.

## The files

| File | What |
|------|------|
| `package.lisp` | the package |
| `out.lisp` | the output cursor (`ao-*`), little-endian access, checksums (`acpi-sum`, `acpi-checksum-set`), `(sig "DSDT")`, the printers' helpers |
| `layout.lisp` | `define-acpi-layout`: a table's or subtable's fields (offset, width, kind) give its printer, field lookup and setter; Generic Address Structures ([ACPI66] 5.2.3.2) |
| `tables.lisp` | the layouts: RSDP (5.2.5), RSDT (5.2.7), XSDT (5.2.8), FADT (5.2.9, to the hypervisor vendor at 268), FACS (5.2.10), DSDT/SSDT (5.2.11), MADT (5.2.12) and its Local APIC, I/O APIC, Interrupt Source Override, NMI Source, Local APIC NMI, Local APIC Address Override, Local x2APIC, x2APIC NMI, GICC, GICD, GIC MSI Frame, GICR, GIC ITS, Multiprocessor Wakeup, LoongArch's CORE/LIO/HT/EIO/MSI/BIO/LPC PIC and RISC-V's RINTC/IMSIC/APLIC/PLIC entries; HPET [HPET10A]; MCFG [PCIFW30]; SRAT (5.2.16) and its eight affinity structures; SLIT (5.2.17); WAET [WAET10]; BGRT (5.2.23); SPCR [SPCR]; DBG2 [DBG2] |
| `sexp.lisp` | the form's reader: lists, symbols, keywords, integers (`#x`, `#o`, `#b`, decimal), strings (`\xNN`), `$N` slots, comments |
| `amlop.lisp` | the AML opcode table of [ACPI66] 20.3-20.4 (operand kinds, the body: terms, fields, bytes, elements; form and ASL names) |
| `aml.lisp` | the AML node arrays, the namespace (names resolved by the search rules of 5.3, methods' argument counts), NameString ([ACPI66] 20.2.2) |
| `amldec.lisp` | the decoder: PkgLength (20.2.4), names, method calls by the namespace (two passes: the first finds every method) |
| `amlenc.lisp` | the encoder: PkgLength the decoded byte count, or the fewest bytes |
| `res.lisp` | resource descriptors (6.4): IRQ, DMA, start/end dependent functions, IO, Fixed IO, Fixed DMA, Memory24, Generic Register, Memory32, Memory32Fixed, Word/DWord/QWord address spaces, Extended Interrupt, GPIO, I2C and SPI serial bus; the ASL printers (IRQNoFlags ... I2cSerialBusV2) |
| `asl.lisp` | the ASL listing (DefinitionBlock; External shown alone where iasl put it in If (Zero)) |
| `lform.lisp` | the Lisp form of a table or of AML |
| `option.lisp` | the command line's ACPI options (header fields, a dumped set), every machine's |
| `form.lisp` | the form's interpreter: AML and tables made from it; `define-acpi-form` |
| `aslread.lisp` | ASL read into the form's nodes: operators, ASL 2.0 expressions, fields, resource macros |
| `loader.lisp` | `form-set`: a set of tables, its RSDP and its table-loader script |
| `input.lisp` | tables from a file: binary tables one after another, ACPICA acpidump's text, a memory image (RSDP found in E0000h-FFFFFh, 5.2.5.1) |
| `dump.lisp` | a dumped set in place of the machine's, or merged over it: pointers, checksums and the script made again |
| `check.lisp` | the checks: checksums, lengths, subtables, pointers, AML read and written again |

## The form

A table is `(NAME :key value ... (subtable :key value ...) ...)`. NAME is the layout's (`fadt`, `madt`, `hpet`,
`mcfg`, `srat`, `slit`, `waet`, `bgrt`, `spcr`, `dbg2`, `rsdt`, `xsdt`, `facs`, `rsdp`); its keys are the
layout's fields (`acpidis --lisp` prints them all, with each offset as `#|024h|#`). The header's keys are `:rev`,
`:oem`, `:oem-table`, `:oem-rev`, `:creator`, `:creator-rev` (defaults: XSPE). `:length N` makes a table shorter
than its layout (an ACPI 2.0 FADT is `:rev 3 :length 244`). A GAS is `(gas SPACE WIDTH OFFSET ACCESS ADDRESS)`.
A subtable of no layout is `(entry (bytes...))`; bytes past the layout are `:tail (bytes...)`. A table of no
layout is `(table "SIG" :data (bytes...))`.

AML is `(definition-block "DSDT" REV "OEM" "TABLE" OEM-REV term...)`. A term is `(OPERATOR operand... body...)`
with the operator's name in Lisp style (`scope`, `device`, `name`, `method`, `operation-region`, `field`,
`index-field`, `bank-field`, `if`, `else`, `while`, `return`, `store`, `add`, `lequal`, `notify`,
`create-dword-field`, `mutex`, `event`, `processor`, `power-resource`, `external` and the rest of [ACPI66] 20).
Integers are numbers (the encoder takes Zero, One, Ones or the smallest constant); a string is a string; a name
is a symbol (`\\_SB.PCI0` for the root: `\` escapes in the reader). A method call is `(call NAME args...)`.
Other forms: `(eisaid "PNP0A08")`, `(buffer SIZE bytes...)`, `(package N elements...)`, `local0`-`local7`,
`arg0`-`arg6`, method flags `(ARGC serialized SYNC)`, field flags `(dword-acc no-lock preserve)`, region spaces
by name (`system-memory`, `system-io`, `pci-config` ...), External types by name (`method-obj`). A field element
is `(NAME BITS)`, `(:offset BYTE)`, `(:reserved BITS)`, `(:access TYPE ATTRIB)`, `(:connect ...)`. A resource
template is `(resource-template (DESCRIPTOR :field value ...) ...)` with the layouts of `res.lisp` (`io`,
`irq-no-flags`, `memory32-fixed`, `dword-memory`, `qword-memory`, `word-bus-number`, `interrupt :interrupts
(...)`, `gpio :pins (...) :source "\\_SB.GPI0"`, `i2c-serial-bus`, `spi-serial-bus` ...).

An External outside an If is put in `If (Zero)`, as iasl puts it, so that the AML matches iasl's.

## A machine's table set (q35 and the like)

`(form-set TOP CAPACITY)` takes one `(acpi-tables ...)` form and makes, in the staging area:

- `*set-tables*` / `*set-tables-size*`: the file `etc/acpi/tables`, every table of the form in its order (FACS
  64-byte aligned, the others 8), the RSDT and XSDT last;
- `*set-rsdp*` / `*set-rsdp-size*`: `etc/acpi/rsdp` (revision 0, 20 bytes, with no XSDT; revision 2, 36 bytes,
  with one; or an `(rsdp ...)` form's);
- `*set-loader*` / `*set-loader-size*`: `etc/table-loader`, the commands: ALLOCATE the RSDP (F segment, align
  16) and the tables (high, align 64); an ADD_POINTER for each pointer; an ADD_CHECKSUM for each table (not the
  FACS) and for the RSDP's checksums.

A pointer field holds `(ref "SIG")` (the FADT's `:firmware-ctrl (ref "FACS") :dsdt (ref "DSDT")`, `:x-dsdt`, an
`:entries ((ref "APIC") ...)`): the field gets the table's offset in the file, which the firmware turns into its
address. An `(rsdt)` or `(xsdt)` with no `:entries` lists every table but the FACS and the DSDT. It returns 0, or
-1 when the form was wrong (each fault said with its line).

For q35 (README of `src/sys/q35`, its fw_cfg in `fwcfg.lisp`), at boot, after the other fw_cfg items:

```lisp
(define-acpi-form q35-acpi (ram-top)
  (acpi-tables
    (facs)
    (definition-block "DSDT" 1 "XSPE" "Q35" 1 ...)
    (fadt :rev 3 :length 244 :firmware-ctrl (ref "FACS") :dsdt (ref "DSDT") :sci-int 9 ...)
    (madt :local-apic-address #xFEE00000 :flags 1 (local-apic ...) (io-apic ...) ...)
    (hpet :event-timer-block-id #x8086A201 :base-address (gas system-memory 0 0 0 #xFED00000))
    (mcfg (mcfg-allocation :base-address #xB0000000 :segment 0 :start-bus 0 :end-bus #xFF))
    (waet :emulated-device-flags 2)
    (rsdt)))

(aml-reset (stage-alloc #x100000) #x100000)       ; the AML nodes' pool
(when (= (form-set (q35-acpi *ram-top*) #x10000) 0)
  (fwcfg-add-file *fwcfg* (stage-string "etc/acpi/rsdp") *set-rsdp* *set-rsdp-size*)
  (fwcfg-add-file *fwcfg* (stage-string "etc/acpi/tables") *set-tables* *set-tables-size*)
  (fwcfg-add-file *fwcfg* (stage-string "etc/table-loader") *set-loader* *set-loader-size*))
```

In the machine's `define-machine-options`, `(:acpi)` gives it the ACPI options of every machine
([docs/run.md](../../../docs/run.md), "ACPI tables"): the header fields and a dumped set (`--acpi-tables`,
`--acpi-merge`), which `form-set` applies by itself; `tests/lib/acpi/runopt.lisp` is a machine that does it.
And in `src/sys/q35/files.cmake`, before the machine's files: `include(${CMAKE_CURRENT_LIST_DIR}/../../lib/acpi/files.cmake)`.
The machine's Lisp then uses `lib.acpi` (or its package uses `:lib.acpi`). A whole q35-shaped set is
`tests/lib/acpi/q35set.lsp` (for the tools) and `q35-form` in `tests/lib/acpi/acpi.lisp`, whose test runs the
script as firmware does and checks the result. Tables can be made without a set too: `form-table` writes one
table at the output cursor (`ao-begin`), for a machine that places its own tables in guest memory.

## Tests

`ctest -R acpi`:

- `acpi_lib`, `lower_acpi_lib` (`tests/lib/acpi/acpi.lisp`): PkgLength at its 1-, 2- and 3-byte limits, an SSDT
  made from a form and read back (form and ASL), and the q35-shaped set with its script run;
- `acpi_pkglen`: PkgLength's 4-byte limit on a MiB Buffer, lowered only;
- `acpi_options` (`runopt.lisp`, `runopt.cmake`): a machine that names `(:acpi)`, built and run: `--help`, the
  header options, a dump merged, refusals;
- `acpi_tools` (`tools.cmake`): the tools on the set, the header options and a dump (`dumpset.lsp`) merged
  and in place; ASL read (`asl20.asl`: one of each kind of what the reader reads) to AML, its acpidis ASL and
  Lisp form back to the same bytes, the set's DSDT from its ASL to its bytes, a Switch refused; with iasl,
  `iasl -oa` and acpiasm give the same AML of the samples, of `asl20.asl` and of the set's DSDT's ASL;
  `iasl -d` on each table, two ASL samples
  compiled by iasl, disassembled by acpidis and compiled again to the same AML, and iasl's templates of 13
  tables through acpichk and their forms. Skipped (77) after the checks without iasl when iasl is not found.

Checked by hand once (not in git): the tables of `qemu-system-x86_64 -machine q35` 11.1.2, from a RAM image taken
with the monitor's `pmemsave` in a run with `-display none`: all 9 pass acpichk; their forms make the same bytes;
the DSDT's ASL (8445 bytes) compiles with `iasl -oa` and with acpiasm to the same AML, QEMU's; the field values of the FADT, HPET and WAET equal
iasl -d's.

## Limits

- The ASL printer writes a name as it is: a name that is an ASL keyword (WAIT, for one) is valid AML, but iasl
  cannot compile that listing.
- The ASL reader (`aslread.lisp`) makes what iasl makes with its optimizations off (`iasl -oa`): a number
  is its prefix and bytes (`0x01` stays BytePrefix 01, `One` is OneOp), no constant expression is folded and no
  NamePath is made shorter. iasl's default AML differs where it folds (`ShiftLeft (One, 7)` to 0x80), makes
  `0xFFFFFFFF` Ones in a table of revision 1, or shortens `\_SB.DEV1` to `DEV1` from inside `\_SB`: that
  needs its namespace and is not done here.
- Not read (refused with the line): Switch/Case/Default, Include, Printf/Fprintf, the descriptor macros with no
  layout here (ExtendedMemory, ExtendedIO, ExtendedSpace, VendorShort, VendorLong, UartSerialBus, CSI2,
  PinFunction, PinConfig, PinGroup*, ClockInput), a descriptor's name used as a field (`BUF0._MIN`, which iasl
  makes an offset), a vendor-data argument of GpioInt, GpioIo and the serial buses. Method's and External's
  return and parameter types make no AML: only External's parameter count is taken, and with no parameter
  types given, the count of the first call of a name ending in the External's NameSeg (what iasl 20250807
  writes there; *unverified* beyond the cases tested).
- The subtables of a MADT or SRAT with no layout here (IOSAPIC, LSAPIC, Platform Interrupt Sources), and one
  shorter than its layout (an older revision: ACPICA's 16-byte Multiprocessor Wakeup, its 14-byte LPC PIC), are
  printed and made as `(entry (bytes...))`.
- WRITE_POINTER is written by `loader-write-pointer` but no form makes one yet (it is for files the guest writes
  back, such as the VMGENID and the hardware error log).
