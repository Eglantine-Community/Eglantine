/* SPDX-License-Identifier: GPL-3.0-or-later */
/* synth.s's layout: the text at 10000h, the data at 20000h, the entry its OPD */
ENTRY(opd)
SECTIONS
{
  . = 0x10000;
  .text : { *(.text) }
  . = 0x20000;
  .data : { *(.data) }
  /DISCARD/ : { *(.comment) *(.note*) }
}
