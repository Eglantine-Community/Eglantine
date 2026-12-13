# SPDX-License-Identifier: GPL-3.0-or-later
# The kinds of machine (docs/machines.md, "The names"): each machine.cmake gives its own XSPE_MACHINE_KIND, and
# this file gives each kind's group for the front ends (tools/gui: xmb shows each group as a category of its
# bar). The build does not read it.
#
#   XSPE_MACHINE_KINDS               the kinds, in the order that a front end shows their groups
#   XSPE_MACHINE_KIND_GROUP_<kind>   the words of the kind's group; kinds with the same words are one group
#   XSPE_MACHINE_KIND_ICON_<kind>    the group's icon: console, handheld, arcade, computer, phone or chip
#
# A machine whose kind is not in XSPE_MACHINE_KINDS is in the last group, and the front end says so.
set(XSPE_MACHINE_KINDS home handheld arcade computer phone program chip)
set(XSPE_MACHINE_KIND_GROUP_home "Home consoles")
set(XSPE_MACHINE_KIND_ICON_home console)
set(XSPE_MACHINE_KIND_GROUP_handheld "Handhelds")
set(XSPE_MACHINE_KIND_ICON_handheld handheld)
set(XSPE_MACHINE_KIND_GROUP_arcade "Arcade")
set(XSPE_MACHINE_KIND_ICON_arcade arcade)
set(XSPE_MACHINE_KIND_GROUP_computer "Computers")
set(XSPE_MACHINE_KIND_ICON_computer computer)
set(XSPE_MACHINE_KIND_GROUP_phone "Phones")
set(XSPE_MACHINE_KIND_ICON_phone phone)
set(XSPE_MACHINE_KIND_GROUP_program "Miscellaneous")
set(XSPE_MACHINE_KIND_ICON_program chip)
set(XSPE_MACHINE_KIND_GROUP_chip "Miscellaneous")
set(XSPE_MACHINE_KIND_ICON_chip chip)
