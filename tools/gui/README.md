<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# tools/gui: the kit builder

`tools/gui` builds a kit for people who do not want to use CMake. You choose
a console, read what it is made of, choose a mode and press **Build**. The
program builds `kit.<console>.<model>.<mode>` with the system's `cc`. The log
shows each command it runs and that command's output while the build runs.

It is one C99 program, built by the system's `cc` with plain Xlib. It does
not use Motif or any other toolkit. It draws in Motif's style itself. The
same program also runs on MS-DOS, on the VGA's 320x200 screen (see
[On MS-DOS](#on-ms-dos)). A second front end, `dumb`, does the same with
SDL 3 and plain words for people who know little about computers (see
[The dumb GUI](#the-dumb-gui)). A third, `xmb`, does the same as `dumb`
with the cross bar of RetroArch's legacy XMB menu (see [The cross-bar GUI](#the-cross-bar-gui)).

## Deprecated front ends

`xmb` is the GUI of xspe. The window in Motif's style (`gui`, with its
Board, Viewer, ISA and Compiler Explorer tabs) and the dumb GUI (`dumb`)
are deprecated (the user chose this on 2026-12-13):

- They get no new features. The features of this session (more than one
  games folder, the look, the groups of machines, a machine of the user's
  own, the disks and their overlays) are only in `xmb`.
- They still build and run. When one opens its window, it says on stderr
  that it is deprecated and that `xmb` replaces it.
- Their tools of the command line are not deprecated: `--build`,
  `--options`, `--machine-options`, `--accuracy`, `--sync`, `-P` and `-E`
  are the same in the three programs, and `make check` runs them with
  `gui`.
- MS-DOS has only `gui.exe` (`make dos`), because SDL 3 does not run
  there. It stays until `xmb` has a way to draw on the VGA.

```sh
cd tools/gui && make        # POSIX make; X11 from /usr/local, /usr/X11R6 or /opt/X11
./gui                       # the window
./gui --build ps3 hle       # the same build with no window
```

The program finds the source tree in this order:

1. `--src DIR`.
2. The working folder, or the first folder above it that has
   `CMakeLists.txt` and `src/sys`.
3. `./src` or `<program>/src` when it already has `CMakeLists.txt` and `src/sys`.
4. The tree the program was built in.
5. Otherwise `<program>/src` (or `./src`), where the GUI can automatically
   clone `https://github.com/scarletnx/xspe.git` via `libgit2` when built
   with `libgit2` support (`--sync ensure|clone|update|status`).

xspe does not compile itself yet, so the builder needs the sources: it reads
the tree when it runs, and it builds from that tree.

## The window

Deprecated: `xmb` replaces it (see [Deprecated front ends](#deprecated-front-ends)).

The window is a notebook with five tabs: Home (Welcome), Kits (the Kit
manager), Board, Explore (the Compiler Explorer) and Viewer. Tabs and
buttons have short names, the same in the large UI and the small one.
A pointer that rests on one for 0.7 s shows a tooltip that says more.
Tooltips also name the radio buttons and the parts of the Board.

### Welcome

- **Voyager 1**, turning slowly. The CPU draws it: the program builds a
  mesh of the bus, the dish, the booms and the antennas, and fills its
  triangles with a depth buffer and flat shading (`voyager.c`). It does not
  use GL. The picture is redrawn every 40 ms, but only while this tab is
  showing.
- A few words on xspe and kits, and the counts of the tree: consoles that
  build, skeletons, and kits already built.
- **Source tree** and **Build folder**. The build folder defaults to
  `SRC/build-kit/<console>.<mode>`, which `.gitignore` leaves out. Press
  Return in Source tree, or **Rescan**, to read the tree again.

### Kit manager

- **Console** is a Motif option menu: pressing it pops up the list of
  each folder of `src/sys` that has a `machine.cmake`, with the first
  heading of its `README.md`. A skeleton (a `machine.cmake` that stops
  with `FATAL_ERROR`) is shown in grey, and Build stays off for it.

Under it are three sub-tabs:

- **Config** (the configuration):
  - **Accuracy**: **Fast (HLE)** (SDK hooks and speed relaxations on),
    **Balanced (MLE)** (kernel and services answered, relaxations off) or
    **Accurate (LLE)** (hardware modelled under the console's own firmware,
    relaxations off). Only the modes in the machine's `XSPE_MACHINE_MODES`
    can be chosen (`docs/run.md`, `docs/direction.md`, `docs/relaxations.md`).
  - The Vulkan limits: `spec` (the specification's minimums) or `device`
    (`vulkaninfo` on this machine, `cmake/vklimits.cmake`).
  - The **GPU back end** (`XSPE_GPU`): its `STRINGS`, and the values the
    CMake files test beside them (`cmake/kit.cmake`'s `mtl`). The GUI
    configures the tree once with each value. A value the CMake files refuse
    for this console or this host is greyed, and its tooltip is the error,
    for example `src/files.cmake:121: ... the machine nx is described for
    vk;vk-cuda;...`.
    Each value is configured alone (`XSPE_GPUS=VALUE`, one slot), and the
    panel lists `auto` (`XSPE_GPUS`'s default: the processor and every GPU)
    first.
  - **CMake options**: every cache entry the tree's CMake files define, as
    `cmake -LH` lists them. That is `option()`, `set(... CACHE TYPE DOC)`,
    and the `find_*` results, each with the `STRINGS` of
    `set_property(CACHE ...)` and the advanced flag of `mark_as_advanced`.
    They are grouped by the file that defines them, and a group opens and
    closes. **Filter** keeps the names or docs that have its words.
    **Advanced** also shows the advanced and INTERNAL entries. Each entry
    has a control:
    - BOOL: a check box;
    - an entry with STRINGS: a menu;
    - a number, when the default is a whole number and the doc says it
      counts (an index, workers, MiB, bytes): `-` and `+`;
    - other entries: a text field (Return keeps it), with `...` for PATH
      and FILEPATH, a menu of the folders and files to browse.

    The tooltip is the DOC string, the type, the default (what the CMake
    files give this console and mode) and the file. A changed entry has a
    red `*` and its name in bold. The values are kept when the console
    changes.

    The GUI reads them with `gui --options MACHINE MODE --format panel` in
    a child, each time the console or the mode changes. It configures in a
    folder of its own under `$TMPDIR` without the changed values, so the
    defaults are CMake's. Build passes each changed value as
    `-D NAME=VALUE`, which the build's configure takes as `cmake -D` would.
    The log then lists the effective options (`*` for the ones given).

    Some entries are greyed with the reason in their tooltip. Console, Mode
    and Vulkan limits set `XSPE_MACHINE`, `XSPE_MODE` and `XSPE_VK_LIMITS`.
    The GUI's build does not honour `XSPE_MEDIA_HOST` and
    `XSPE_ENABLE_TESTING`: it sets them (none, OFF) itself (`kit_unhonoured` in
    `build.c`), and the log says so at each build.

  On the small screen, Config is one list instead. Its first rows are Mode,
  Vulkan limits, GPU, Filter and Advanced, and the groups follow. Each row
  shows `NAME=VALUE`. The chosen row's control is under the list, one at a
  time.
- **Info** (the description). Quick facts come first: the kit, the main
  CPU, the processors and the number of parts (how many of them this
  mode models). The text under them is read when the program runs, and
  computed again for each mode, because a machine's areas can depend on
  the mode (nx in lle adds the A32 guest and the devices). It shows:
  - the kit's name and the main CPU;
  - the guest ISAs with their models and their README headings, and whether
    each is recompiled onto the CPU host;
  - the GPU hosts;
  - the system areas, with the ones this mode leaves out marked;
  - the devices;
  - the build switches that are on;
  - the first comment of `machine.cmake`.

  None of this is written in the GUI. It comes from `machine.cmake`,
  `cmake/models.cmake` and `cmake/switch.cmake`, run in the GUI's own CMake
  reader, and from the README files.
- **Log**. The build's output as it comes in:
  - commands (`$ ...`) in blue, `-- ...` messages in green and errors in
    red;
  - `[n/total]` for each step;
  - at most 12 rows of a long line (the ctil command names about 300 files).

  The whole log is also written to `<build>/gui/log.txt`.
Under the sub-tabs' page are **Build**, **Stop** (it stops the build's
whole process group) and **Clear** (the log). Build shows the Log. Up and
Down choose a console, Return builds, and Page Up and Page Down scroll the
log.

### Board

A drawing of the machine's board, in black outlines on white
with no colour (`board.c`). It shows where the parts roughly sit, not
the whole machine. The parts come from the same reading as Info
(`mach.c`, `MachParts`):

- **The chip.** It holds the processors: the main CPU (`XSPE_MACHINE_CPU`,
  its outline doubled) and the guests' other models (`XSPE_<ISA>_MODELS`).
  A guest with no models, such as the N64's RDP, is drawn by its ISA's
  name. Each part has a role, read from the first line of its Lisp file,
  or for a modelless guest from its ISA's README heading. The roles are the
  memory controller ("memory controller", "external memory", "RDRAM
  interface"), the GPU ("GPU", "RDP", "graphics", "shader", "3D", ...),
  display ("display", "panel", "video", "scan", ...) and the CPU. The chip
  is laid out by role: the memory controller in a strip on the side the
  RAM is on, the display blocks in a strip along the bottom, the CPUs at
  the top left, the GPU at the top right, and the rest under them.
- **The devices on the chip**, under the processors. They are the Lisp
  files of the machine's own device areas (`sys/<machine>/...`) and of
  the `dev/<x>` area that those files' first lines name. For the Switch
  that is `dev/soc/tegra`, because `soc.lisp` says "the Switch's Tegra X1",
  so the chip is labelled TEGRA.
- **The memories** beside the chip: a file whose name has `ram` or
  `mem`, such as the N64's `rdram.lisp`. A machine with none gets one
  chip called RAM.
- **The controllers** in the board's other room: the other device areas.
  A machine with no device areas gets its own folder's Lisp files
  instead, without the run's files (main, loop, sched, show and the
  like).

A device this mode does not model (a device area outside LLE) is drawn
dashed. Only the outline of the board belongs to a machine. The Switch's
is an L with a notch and screw holes ([BOARDS]); every other machine's is
a rectangle.

Choosing a part opens its Lisp file in the Viewer: a device's own file,
a model's `isa/<guest>/model/<model>.lisp`, or the first Lisp file of a
controller's area. A part's tooltip names its file.

### Viewer

The Viewer shows a Lisp file of the console, highlighted: comments,
strings, keywords, numbers, and each def-form's head and name. **File** is
an option menu of the parts' files. A part chosen on the Board adds its
file to the list.

**Form** is a menu of the file's top-level forms (`sexp.c` reads the file
as data). The first click in the text chooses a form and tints it.
**Text/Graph** switches the chosen form to a graph (`lgraph.c`): a tree
drawn from the left, a node for each atom or form.

- Arithmetic, comparisons and logic whose arguments are atoms are written
  as one infix node: `(+ 5 1)` is `5 + 1`, and `(logand x #xff)` is
  `x & #xff`.
- Each kind of node has its own shape and colour, shown in the legend:
  numbers (hexagon), symbols (box), keywords (cut corners), strings (bars
  at the ends), special forms and macros (a doubled outline, bold; the
  tree's own macros too), calls (a blue band), infix (a capsule), and
  data such as lambda lists and bindings (brackets).
- A node's `-` closes its subtree and `+N` opens it again (N nodes
  hidden). A big form opens with its deep subtrees closed, so that what
  shows can be read, and is never drawn smaller.
- Dragging, the wheel and the arrow keys pan it.
- Choosing a symbol, in the graph or in the chosen form's text, opens its
  `def...` in the tree (the same file first, then the same folder).
  **Back** returns.

### ISA

**ISA** is a menu of `src/isa/*`, and **Contents** is the ISA's
instructions, grouped by file and by `;;; ----` section. The list is made
from the files its `files.cmake` loads (`isa.c`).

An instruction's encoding is read the way its definer's macro builds the
`DEFINSN` call:

- an encoding string passed through;
- an encoding looked up by name in a table that another definer fills;
- a definer that expands to other definers;
- A64's `defa64x` and `defa64w` recipes.

Choosing one shows:

- the encoding as a bit diagram, MSB first, 32 bits a row: fixed bits by
  their value, free bits blank, and each field as one box with its name
  and bit numbers (the tooltip gives its bits);
- the definer, the file and line, the `:doc` and the models;
- its definition as a graph (the Viewer's, with the options closed) or as
  text.

The tool never guesses an encoding. When a definer computes it (`rsx`'s
`(fp-encoding ...)`), or no `DEFINSN` is reached (x86, the API ISAs), the
entry or the whole ISA is shown as **unread**, with the reason. `gui
--isa-list all` prints the counts. Up and Down step through the entries.
On the small screen **Ins** is a menu of the entries, and the button cycles
through the encoding, the graph and the text.

### Compiler Explorer

- **Kits built**. The program lists the kits it finds:
  - `kit.*` in `SRC/build-kit/*/`;
  - `kit` and `kit.*` in each `SRC/build*/` that CMake made.

  Each kit is shown with its machine and mode. These come from its name, or
  from the `CMakeCache.txt` beside it.
- **Guest assembly (in)**, at the top. An editor for the main CPU's assembly. It starts
  with a short loop in that CPU's usual syntax (PowerPC, A64, MIPS or
  x86-64).
- **Host assembly (out)**, under the guest's. **Translate** runs
  `KIT --explore FILE.s` and shows what the kit writes.

Both panes go through one small highlighter (`asmhl.c`). It colours
comments, labels, mnemonics, directives, registers, numbers and strings, and
a disassembly's addresses and bytes. It recognises them by the shape of the
words, so it works for every ISA.

The kit does the translating, so the GUI needs no objdump and no assembler
of its own. A kit built without the option says so in the out pane.

**What the kit is asked for.** A kit built with `-DXSPE_WITH_EXPLORE=ON`
has `--explore` (docs/run.md, "Explore"); the GUI's builds set it. Which
machines have it, and what the others lack, is in docs/run.md.

The GUI's side of the interface:

- `KIT --help` names `--explore` when the kit has it.
- `KIT --explore FILE.s` reads FILE in the main CPU's syntax and recompiles
  it as the kit would recompile a game's code. It writes the host code to
  stdout:
  - a `; ADDRESS: guest instruction` comment line for each guest
    instruction;
  - then the host instructions made from it, as
    `ADDRESS: BYTES  instruction`.
- On an error it exits with a non-zero status and writes `FILE:LINE:
  words`.

The pixels are drawn into memory (`draw.c`) and sent to the window with
`XPutImage`. The program waits with `select` on the X connection and on the
pipes of its children (the build and the explorer's kit). The build runs as
a child process, the program itself with `--build`, in its own process
group. The window keeps answering while the build runs.

The look follows Motif: a grey background, shadows 2 dots wide (light at the
top and left, dark at the bottom and right), etched frames with their titles
in the line, notebook tabs, diamond radio buttons, a sunken ring around the
default button, and scroll bars with arrows. The letters are X11's
misc-fixed fonts, 6x13 and 7x13B ([XMISCFIXED], public domain). They are
compiled into `font.h` by `fontgen.c` (`make fonts`), so the program does
not need the X server's fonts.

## Without a window

The tools of the command line are in `cli.c`. `make kitcli` builds
`kitcli`, a program with only these tools. It needs the system's cc, and
libgit2 when it is there. It needs no X11 and no SDL. `xmb` takes the same
tools before it opens its window (`xmb --build ps1` is `kitcli --build
ps1`), and `make check` runs them through `kitcli`.

```
kitcli --build MACHINE [MODE] [--src DIR] [--out DIR] [--jobs N] [--vk-limits spec|device]
       [--configure-only] [-D NAME=VALUE]...
kitcli --list [--src DIR]                      the consoles and their modes
kitcli --describe MACHINE [MODE] [--src DIR]   a console, its kit and its parts, as text
kitcli --options MACHINE [MODE] [--format lh|gui|panel] [-D NAME=VALUE]...
                                               the CMake files' cache entries (lh: as cmake -LH)
kitcli --machine-options MACHINE FEATURES      the console's own options, read from its description
kitcli --accuracy MACHINE [MODE]               the accuracy preset and its CMake options
kitcli --isa-list ISA|all                      the reading of src/isa
kitcli --sync [ensure|clone|update|status] [--url URL] [--branch NAME]
kitcli -P SCRIPT | -E COMMAND...               the build's own `cmake -P` and `cmake -E`
```

The old window (`gui`) also takes `--shot`:

```
gui --shot FILE.ppm [--tab welcome|kits|board|explore|view|isa] [--angle RAD] [--machine M] [--mode M]
    [--kit PATH] [--translate] [--log FILE] [--size WxH] [--vga] [--popup] [--sub config|info|log] [--open FILE] [--tip X,Y]
    [--form NAME|LINE] [--graph] [--click X,Y]... [--isa NAME] [--insn NAME] [--imode N] [-D NAME=VALUE]...
```

`-D NAME=VALUE` sets a cache entry after the GUI's own entries, as `cmake -D`
would. For example, `-D XSPE_CTIL_WORKERS=1` runs ctil's searches in one
process.

`--shot` draws the window into a PPM file, with no display. It uses the same
drawing code as the window. It has these options:

- `--tab` chooses the tab.
- `--angle` turns the spacecraft.
- `--log` fills the log pane from a file.
- `--translate` presses Translate (on the kit given with `--kit`) and waits
  for the kit's answer.
- `--vga` draws the DOS screen instead: 320x200, 8x8 letters, and the 256
  colours the VGA shows.
- `--popup` opens the tab's option menu, `--sub` chooses the Kit
  manager's sub-tab, `--open FILE` shows a file under `src/` in the
  Viewer, and `--tip X,Y` shows the tooltip for that point. The letters are misc-fixed's 5x8 in 8x8 cells,
  as a stand-in for the BIOS font that DOS uses.
- `--form NAME|LINE` chooses the Viewer's form by its name or its first line, and `--graph` shows it as a graph.
- `--click X,Y` presses and releases there, up to 8 times, before the
  picture.
- `--isa`, `--insn` and `--imode` choose the ISA tab's ISA, entry and view.
- With `--sub config`, `--popup` opens the GPU back end's menu, and `-D`
  gives values as if changed in Config. The options are read to the end
  first, which takes a few seconds because each GPU back end is configured
  once.

Convert the result with `pnmtopng`. `--configure-only` runs the CMake files
and prints what they decided: the Lisp files in their order, the kit's C
sources and the ctil command. You can compare that output with a real
`cmake` configure.

## On MS-DOS

The window has two back ends behind `plat.h`. Both draw the same picture
with the same code (`draw.c`); a back end only shows the picture and
reads the input.

- `xwin.c` is X11's: a window of any size, the picture sent with
  XPutImage.
- `vga.c` is MS-DOS's, for a DJGPP program under a DPMI host (CWSDPMI or
  HDPMI32). It uses these:
  - The screen: VGA mode 13h, 320x200 in 256 colours.
  - The letters: the font the VGA BIOS already has, found with int 10h
    AX=1130h. BH=03h gives the 8x8 one; 8x16 (BH=06h) would leave only
    12 rows on a 200-line screen.
  - The input: the mouse through the int 33h driver, the keys through
    int 16h.

  The facts are in [DOSVGA] and are not checked yet.

A screen smaller than 760x520 gets the small UI. That is DOS's 320x200,
or an X11 window made that small: the choice follows the size, not the
system. The small UI has the same tabs and the same layout as the large
one, with smaller metrics:

- There is one font, 8x8, with no bold: the BIOS font as it is.
- Shadows are 1 dot wide and scroll bars 9 dots; margins are a few dots.
- The words beside the mode and Vulkan radio buttons are left to their
  tooltips.
- The Compiler Explorer's kit is an option menu, as the console is. The
  guest's assembly and the host's run the page's full width, one above
  the other.
- The Welcome tab puts the spacecraft beside the words, and the two
  folders under them.

The look is still Motif's. The palette holds these colours:

- The GUI's own colours, exactly.
- A 6x6x6 cube.
- Greys.

Any other colour (the spacecraft's shading) goes to the nearest entry,
through a table of 32768 cells, 5 bits a channel.

```sh
make dos        # gui.exe, with i586-pc-msdosdjgpp-gcc (`make dos DJGPP=...` for another)
```

`make dos` builds `gui.exe`, but it is not tested:

- There is no DJGPP compiler on the machine this was written on.
  `vga.c` was only checked for syntax, against stand-in headers.
- DOS has no `fork()`, so on DOS each command runs to its end with
  `spawnvp(P_WAIT)` (`spawn.c`). Its output goes to a file, and the log
  reads it when the command ends. A build runs one job at a time.
  Translate runs the same way. Stop has nothing to stop, because the
  window waits while a command runs.

## On Windows

`make win` makes `w64/gui.exe` with MinGW-w64's cross compiler (`WINCC`,
`x86_64-w64-mingw32-gcc` by default). `make win-dumb` makes
`w64/dumb.exe` when `WINPKG` names a `pkg-config` that finds SDL 3 and
FreeType for MinGW. Each system has one code path, chosen when the program
is compiled:

- The children (`proc.c`): POSIX has `fork`, `execv`, pipes, `poll`,
  `waitpid` and a process group. Windows has `CreateProcess` with
  anonymous pipes, `PeekNamedPipe` to know that a pipe has bytes (an
  anonymous pipe has no event to wait on), `WaitForMultipleObjects` for
  the build's jobs, and a job object, so that Stop ends what the child
  started too. A stopped child's status is 143 on both (`PROC_STOPPED`).
- The window (`wwin.c`): a Win32 window. The picture goes to GDI as a
  32-bit top-down DIB, straight from the canvas, with no copy.
- The POSIX names that Windows' C library has not (`win/`): `uname`,
  `fnmatch`, `glob`, `realpath` (with `/` between the names), `setenv`,
  `sysconf`, and `mkdir` with two arguments. There are no symbolic links.
- An absolute path is one from `/` or from a drive (`C:/`), in the CMake
  reader and the build (`path_is_abs`).

Tested under Wine 11 (no Windows machine here): `-P` of `regex.cmake` and
`relpath.cmake` gives cmake's output; `execute_process` gives a child's
stdout, stderr, exit code and working folder; a program that is not there
gives 127; `file(GLOB)` and `file(GLOB_RECURSE)` find files from a drive;
`--machine-options` reads the fixture. Not tested: the window on Windows,
and a kit's build there. The build needs a C compiler that the Windows
side can run (`cc` on the `PATH`, or `CC`), and the tree's CMake files and
ctil have not been run on Windows.

## The dumb GUI

Deprecated: `xmb` replaces it (see [Deprecated front ends](#deprecated-front-ends)).

`dumb` is a second front end of the kit builder. It is for people who know
little about computers. It does what the window does: choose a console and
a mode, make the kit, and show the log. It also has a library of games. The
words are plain, the basic choices come first, and the details are behind
one **More** on each screen.

```sh
cd tools/gui && make dumb   # needs pkg-config, SDL 3 and FreeType; fontconfig if it is there
./dumb                      # the window
./dumb --games ~/Games      # the window, with this games folder
```

It uses the same logic as `gui`, not a copy of it: `mach.c` reads the
consoles, `front.c` finds the kits and runs the children, and the build is
the program itself with `--build` (`build.c`). So `dumb` is also the
build's `cmake -P` and `cmake -E`, as `gui` is.

### The screens

- **Start**: three large tiles: **Games**, **Consoles** and **Messages**
  (the log). While a kit is made, a tile shows its progress. While a game
  runs, a tile stops it.
- **Consoles**: a tile for each console whose games the library knows,
  with a tick when its kit is made. **More** also shows the other machines
  and, in grey, the skeletons.
- **A console**: "Ready to play" or "Not made yet", the mode as plain words
  ("Games" for HLE, "Homebrew" for MLE, "Whole console" for LLE; only the
  modes in its `XSPE_MACHINE_MODES`), and **Make it**. HLE is chosen first
  where the machine has it, else the machine's first mode. **More** shows
  the kit's file name, the build folder, the source tree, the Vulkan limits
  ("Standard" is `spec`, "This computer's" is `device`), the number of
  jobs, and the two groups below. You can make a kit and play with no
  choice at all: each choice starts at its default.
- **Graphics driver** (in More): "Automatic: the processor and every GPU
  of this computer" (`XSPE_GPUS=auto`, docs/multigpu.md), then the values
  of `XSPE_GPU` that the CMake files take for this console and this
  computer, each alone, in plain words ("Vulkan", "3dfx Voodoo card", ...).
  The program runs `dumb --options MACHINE MODE --format panel` in a child,
  as `gui`'s Config does, and shows only the values with no refusal.
  Automatic, `XSPE_GPUS`'s default, is marked "(usual)" and is chosen
  first. Another choice is kept as `gpu.<machine>`, and the build gets it
  as `-D XSPE_GPUS=VALUE`, one slot.
- **Files and options of this console** (in More): the console's own
  options, read from its description before its kit is made: the
  `define-machine-options` form of `src/sys/<machine>/main.lisp`
  (`mopts.c`). The reader takes the branch of each `build-case` that the
  build's switches take, and expands the machine's own macros of the form
  `` (defmacro NAME (&rest MORE) `(define-machine-options ... ,@MORE)) ``. It
  evaluates nothing else, and refuses another form with its reason. The
  switches come from the made kit's `gen/build.lisp`, else from the
  `@features` line of `--options`. Only a file or a folder (`:path`, a path
  shorthand) and an on-off flag are shown. An option that only other modes
  need (`:needs`, docs/run.md, "The files a mode needs") is not shown, so
  the PS1's `--bios` is not shown in HLE. One that this mode needs comes
  first, marked **Needed**. A file is chosen in SDL's file dialog. Each
  choice is kept as `opt.<machine>.<mode>.<option>`, and the game runs as
  `KIT OPTION VALUE ... FILE`.
- **One file first**: when a game starts in a kit whose mode needs a file
  that is not chosen yet, a dialog says so in plain words and opens the
  file dialog. The game starts when the file is chosen. In HLE it never
  asks.
- **Making**: "Getting ready" while the CMake files run, then "step N of
  M" with a bar, from the build's `[n/total]` lines. **Stop** stops the
  build's process group. **More** shows the log. The log is also written to
  `<build>/gui/log.txt`, as `gui` writes it.
- **Games**: the files of the games folder, and of its folders two levels
  down, whose extension is a game's. A `.bin` with a `.cue` beside it is
  not shown: the `.cue` is the game. **Choose folder** opens SDL's folder
  dialog. The folder is kept in `$XDG_CONFIG_HOME/xspe/dumb.cfg` (else
  `~/.config/xspe/dumb.cfg`, or `--conf FILE`), with the choices of More,
  as `NAME=VALUE` lines.
- **Play**: a dialog with the consoles whose kit is made. The consoles that
  the extension names come first, as "Suggested". The game runs as
  `KIT FILE`, and its output goes to Messages.

A game's icon comes from the extension of its file name only (`icons.c`).
The program never opens or reads a game's file. There are four icons, each
drawn with rectangles and letters, with no image files:

| Icon | Extensions |
|---|---|
| A disc | `.iso`, `.cue`, `.bin`, `.chd`, `.cso` |
| A box (a package) | `.pkg`, `.vpk`, `.nsp`, `.cia` |
| A cartridge | `.xci`, `.nes`, `.gb`, `.gbc`, `.gba`, `.nds`, `.3ds`, `.z64`, `.n64`, `.v64`, `.md`, `.gen`, `.smd`, `.a26` |
| A window (a program) | `.elf`, `.self`, `.nro`, `.nso`, `.xbe`, `.exe`, `.dol`, `.pbp`, `.jar`, `.swf` |

The keys: Escape, Backspace and Android's back button go back, or close a
dialog. Tab and the arrows move the focus, and Return or Space presses. The
wheel and Page Up and Page Down scroll.

### The look

- Flat: rectangles of one colour, no bevels and no gradients. Large tiles
  and large letters.
- A small palette: a dark grey background, white and grey words, three
  pastel accents (violet, yellow, green) with dark words on them, a pastel
  red for Stop and for errors, and a pastel grey (`metro.h`).
- Short fades, made with alpha in the software renderer: a screen fades
  into the next in 0.22 s, a dialog fades in and out in 0.18 s, and a
  control is lit in 0.12 s when the pointer comes on it. A press flashes
  for 0.25 s.

### Phones and small windows

The same screens fit a phone. The page is the window's safe area (SDL's
`SDL_GetWindowSafeArea`, which leaves out a notch and the system bars),
less a margin. All sizes are multiplied by the display's scale
(`SDL_GetWindowDisplayScale`, or `--scale`). A page under 640 points wide
is narrow:

- The grids have fewer, wider columns. The tiles stretch to the page.
- A screen's own action (More, Change folder, Clear) goes under the title.
- The buttons stack, and each is as wide as the page.
- The details put each label over its value.

Each screen scrolls when it is longer than the window. A drag scrolls too:
a press that moves more than 12 points presses nothing. A finger leaves no
highlight behind it.

### How it draws

The program writes 32-bit pixels (0x00RRGGBB) into memory, with `draw.h`'s
`Canvas`. When the window surface is 32-bit XRGB, the canvas is the
surface's own pixels, and there is no copy. Else the canvas is the
program's own memory, and `SDL_BlitSurface` converts it once for each
picture. SDL's GPU renderer is not used.

The letters come from the system's FreeType (`ftext.c`). The fonts are the
system's: fontconfig's choice for `sans-serif` (regular, bold and light)
and `monospace` (the log), when the build has fontconfig. Else the first
file of a fixed list of the usual paths that FreeType can open (DejaVu,
Noto and Liberation on Linux and the BSDs, Arial on macOS, Segoe UI on
Windows). `--font FILE` gives one file for all. When no font is found, the
program stops and names the paths it tried. No font is in the tree.

Each glyph is rendered once for each size and kept. A picture is drawn only
when something changes: an event, a child's output, or a fade that runs.

### Without a display

```
dumb --shot FILE.ppm [--screen home|consoles|console|build|games|log] [--machine M] [--mode M]
     [--more] [--dialog play|quit] [--game N] [--log FILE] [--games DIR] [--size WxH]
     [--click X,Y]... [--key NAME]... [--wait MS] [--dump FILE]
dumb --build MACHINE [MODE] [--src DIR] [--out DIR] [--jobs N] [--vk-limits spec|device] [-D NAME=VALUE]...
dumb --options MACHINE [MODE] [--format lh|gui|panel]
dumb --machine-options MACHINE FEATURES
```

`--shot` runs the real window loop with SDL's offscreen video driver
(unless `SDL_VIDEODRIVER` names another), then writes the picture as a PPM
file:

- `--click` is a press and its release, given to SDL as events. The
  presses go in turn, each after the screen and the dialogs stop fading.
- `--wait` is the time after the last press (400 ms by default). A small
  value shows a fade in its middle.
- `--log` reads a file as a build's output, with its progress.
- `--size 390x800` shows the phone layout.
- With `--shot`, the configuration file is read only when `--conf FILE`
  names it, and it is never written. A test gives its own file, for example
  with `gpu.ps1=voodoo` or `opt.nx.mle.--keys=PATH`.

### What it does not do yet

- Of the CMake options of `gui`'s Config, it shows only `XSPE_GPU`. A kit
  made with it has the other options' defaults, as `gui --build` without
  `-D` has.
- A kit option that takes a number or a word (for example the PS1's
  `--cpi`) is not shown. Its default applies.
- It has no Board, Viewer, ISA or Compiler Explorer.
- A phone build is not made yet. The layout is ready for it, but the build
  runs children with `fork()`, which iOS does not allow, and a phone has no
  C compiler to make a kit. On a phone, the program could only run kits
  that another computer made.
- SDL's folder dialog may not open everywhere (for example, the offscreen
  driver). Then a dialog says so, and `--games` gives the folder.

## The cross-bar GUI

`xmb` is a third front end. It does what `dumb` does, with the same
functions, defaults and options, and with the look of RetroArch's legacy
XMB menu ([RETROARCH] in `docs/refs.md`, v1.22.2): the categories (Games,
a category for each group of machines, Making, Messages, Settings) are on
one horizontal line, and the items of the chosen category are in a column
under it. The items before the chosen one go above the line. A choice opens
a list of its own, which comes in from the right while the column moves to
the left.

The groups of machines come from the tree, not from the GUI: each
`machine.cmake` gives its kind (`XSPE_MACHINE_KIND`), and
`cmake/kinds.cmake` gives the order of the kinds, the words of each kind's
group and its icon (docs/machines.md, "The names"). The groups now are Home
consoles, Handhelds, Arcade, Computers, Phones and Miscellaneous (programs
and chips). A group with no machine is not shown. A machine of a kind that
the file does not declare is in the last group, and its item says so. A
tree with no `cmake/kinds.cmake` has one category, Consoles, for all the
machines.

```sh
cd tools/gui && make xmb    # needs pkg-config, SDL 3 and FreeType; fontconfig if it is there
./xmb                       # the window
./xmb --games ~/Games       # the window, with this games folder
```

It has no logic of its own. The shell in `front.c` (the consoles, the
kits, the games, the configuration, the build, a game, the options child,
a file that a mode needs) and the SDL parts in `sdlfe.c` (the canvas, the
file dialogs, `--shot`'s presses, the command line) are the ones that
`dumb` uses. Only the drawing and the input are in `xmb.c`. Its choices go
in `xmb.cfg`, beside `dumb.cfg`, with the same keys.

### Games folders

The games come from one or more folders. The last item of Games, **Games
folders**, opens their list: each folder with the number of its games, and
**Add a folder**, which opens the folder dialog. Enter on a folder opens a
dialog with **Move up**, **Move down**, **Remove** and **Cancel**. Remove
takes the folder out of the list only. The games of the first folder come
first, each folder's in the order of their names, and a game of a folder
inside another folder of the list is shown once. With more than one
folder, the words under a game name its folder.

The folders are kept in the configuration as `games.0=DIR`,
`games.1=DIR` and so on, in their order. A file with the older `games=DIR`
gives the first folder, and the next change writes `games.0`. `--games
DIR` gives the one folder of this run and does not change the file.
`dumb`'s **Choose folder** makes the list that one folder.

### Disks

A machine whose description declares a run of disks (`:shorthand "--hda"
... :through "--hdd"`, docs/run.md "Disks") gets these rows in its
console's panel:

- **Start it**: the machine starts with no game, from its own disks.
- **Disk hdX**, for each disk chosen: its image, and in the row's words
  its overlay `IMAGE.xov` (read from the overlay's header): the blocks
  changed and not committed, no changes, or a file that is not its
  overlay. Enter opens its choices: choose another image, commit at the
  next run (or keep the changes apart), write in place (`--hdX-rw`) or to
  its overlay, and remove.
- **Add a disk**: an image for the first free letter.

The disks are kept as the options of the run
(`opt.<machine>.<mode>.--hdX` or `.--hdX-rw`). A mark to commit is
`commit.<machine>.<mode>.hdX`. The next run gives `--commit hdX` after
IMAGE, and the mark goes. The kit takes one NAME after `--commit`, so
two marked disks take two runs. A commit cannot be undone: the dialog
says so.

### Memory and cards

A machine whose description declares `-m` (`:shorthand "-m" ... :mib (LO
HI)`) gets a **Memory** row. Enter, then Left and Right step through the
sizes, and Enter keeps one (`opt.<machine>.<mode>.-m=MIB`). The first
size is "Its own": the run gives no `-m`. When the description also gives
the board's banks (`:banks (:simms 2 :bits 32 :table +simm-table+)`, the
table a list or a constant in the machine's own Lisp files, read as
data), the sizes are the rows of that table. The focused row then shows
a picture of the banks: each bank's SIMMs with their size, and an empty
socket as an outline. The row's words say the same ("Bank 0: 2 SIMMs of
16 MiB (4M x 32)"). Without a table, the sizes are the powers of two from
LO to HI.

Each card that a `-device` declares gets a row, On or Off, changed as a
setting is (`opt.<machine>.<mode>.-device#DRIVER=DRIVER`). The run gives
`-device DRIVER` for each card that is on. The cards' properties
(`irq=`, `iobase=`) are not shown yet: each card has its defaults.

### My own machines

A console's panel ends with **Save as my own machine**. It copies the
choices shown (memory, disks, cards, files, flags) to a machine of the
user's own, "My TITLE" (`mine.N=BASE`, `mine.N.name=TITLE`, and the
choices as `opt.BASE~N.<mode>.<option>`). The new machine is listed under
its base in the category, uses the base's emulator, and opens its own
panel, where each change is its own. **Remove my machine** takes out its
choices: the files of its disks stay. A user's machine cannot be renamed
in xmb yet (no text entry): the name is in the configuration file.

### Look

Settings, **Look** opens the choices of the look. Each row changes as a
setting does (Enter, Left and Right, Enter or Escape), and the screen shows
the new value before Enter keeps it:

- **Colours**: the four corners of the background. Electric Blue is
  RetroArch's default (below); Midnight, Forest, Sunset and Graphite are
  xspe's own. Kept as `ui.theme=NAME`.
- **Background**: the gradient and the wave, the gradient alone, or one
  colour (the mean of the corners). The wave is drawn for each picture, so
  one colour costs the least. Kept as `ui.bg=wave|gradient|flat`.
- **Categories of the bar**: each category, in the order of the bar. Enter,
  then Up and Down move it, and Left and Right show or hide it. Settings
  cannot be hidden, because this list is in it. Kept as
  `ui.order=games,home,...` (a category by its name: `games`, `making`,
  `messages`, `settings`, or the first kind of a group of machines) and
  `ui.hide=...`. A category that `ui.order` does not name (a new group of
  machines) keeps its own place.

### The legacy look

The values come from RetroArch's `menu/drivers/xmb.c` and
`gfx/gfx_animation.c` (GPL-3.0-or-later; `xmb.c` keeps their copyright
lines):

- The layout is `xmb_layout_ps3`, at a scale of width / 1920: icons of
  128, a horizontal spacing of 192 and a vertical spacing of 64, the top
  margin 272 and the left margin 336, the label 85 after the icon, a value
  670 after the label, the labels at 32 and the sublabels at 22. The chosen
  item is 3 steps under the line, the next ones 5 steps and more, and the
  ones before it go above the line (`xmb_item_y`). A passive icon is at
  half size and at 0.75 opacity.
- A screen held upright gets `xmb_layout_psp` (spacings 250 and 82, the
  left margin 136, the labels at 26 and 18), at width / 1920 * 1.5.
  RetroArch takes this layout only for a screen of 320x240 or less. xspe
  takes it for a phone, and keeps the scale at 0.42 or more and the letters
  at 15 and 12 points or more, so that they can be read.
- The colours are the Electric Blue theme, RetroArch's default
  (`gradient_electric_blue`): one colour at each corner of the screen,
  1,2,67 at the lower left, 1,73,183 at the lower right, 1,93,194 at the
  upper left and 3,162,254 at the upper right. The quad is two triangles,
  as in GL, and each colour changes linearly in each triangle. The words
  are white, with a drop shadow of the colour times 0.3, at 1 to 2 dots.
- Over the gradient is the simple ribbon (`pipeline_xmb_ribbon_simple`):
  a strip of 64 x 64 points that waves with time. Each of its triangles
  makes the colour under it 5% brighter, so a fold of the strip, where
  triangles lie over triangles, is brighter.
- The moves are tweens of 166.67 ms (`XMB_DELAY`): the positions with an
  out-quad ease, the opacities with an out-circ ease. The list fades in at
  the start in 4 times that. A dialog is a black layer at 0.75 opacity
  with its words in the middle.

No file comes from RetroArch or its assets: each icon (the categories,
the actions, the kinds of game, the radios and switches) is drawn in
`xmb.c` from lines, discs, rings and fills, in the flat white style of the
monochrome theme. The console boxes show the console's short name. The
letters are the system's font, through FreeType, as in `dumb`.

The drawing is light enough for a software rasteriser. The heights of the
ribbon's 4096 points are computed as RetroArch's vertex shader does. Between
two columns of points, each band of the strip lies between two straight
lines, so each column of pixels gets the span of rows that each band
covers: 63 spans for each column. The spans go into a table of
differences, and the pass over the rows adds them up. Each pixel of the
background is written once, with the gradient times 1.05 to the power of
the number of bands over it, from a table. Rows with no band get the
gradient alone. There is no blur, and no pixel is read many times.
`xmb --bench N` draws N pictures and prints the mean time. On the build
machine: 1.4 to 1.5 ms at 1280x720, 0.7 to 0.8 ms at 640x480 (0.16 to
0.19 ms and 0.06 to 0.14 ms with the gradient alone). Of 1.4 ms, about
0.26 ms is the points, 0.29 ms the spans, and the rest the pixels.

### The input

- Keys: Left and Right move along the bar, Up and Down along the column,
  Page Up and Page Down by 8, Home and End to the first and the last item,
  row, button or line of Messages. Enter or Space opens; Escape or
  Backspace goes back (at the top: the Quit dialog). The category of the
  bar at the end is the first one at the next start (`ui.cat`).
- A setting with a value (Jobs at once, Graphics limits, an on-off option
  of a console) does not change while you move through the list. Enter
  starts the change: the value shows between `<` and `>`, and Left and
  Right (Page Up and Page Down: 8 for a number, the wheel: 1) change it.
  Enter keeps the new value, Escape keeps the old one. While a value
  changes, Up and Down do nothing. A press on the setting keeps the value,
  a press anywhere else keeps the old one. Jobs at once and Graphics
  limits are kept in the configuration (`jobs=N`, `vk=device`), so the
  next start has them too.
- A mouse or a finger: a press on a category or an item chooses and opens
  it. A drag across moves the bar, and a drag up or down moves the column
  or the open list. The wheel does the same. The arrow at the left of an
  open list closes it. SDL gives a finger's touches as presses of the
  mouse.
- An SDL gamepad: the pad and the left stick move, A (south) opens, B
  (east) and Back go back, the shoulders move by 8.

`--shot` and the other options are those of `dumb`
([Without a display](#without-a-display)), with these screens and
dialogs: `--screen games|consoles|console|build|log|settings`,
`--dialog play|quit`. In `--shot`, the animations use a clock of 1/60 s for
each picture, so the pictures are the same each time; `--wait` is in real
time, so a child (the options child) has its time.

Two more options are for the tests, and only `xmb` takes them:

- `--key NAME` gives a key to the input, in turn with the `--click`
  presses: `left`, `right`, `up`, `down`, `enter`, `esc`, `pgup` and
  `pgdn`. An unknown name stops the program with exit status 2.
- `--dump FILE` writes what the screen shows as text: the bar (the chosen
  category in brackets), the items of the column, the open list with its
  rows (`>` is the chosen one, `info` a row that does nothing, `off` a row
  that is off now), the dialog's buttons and the last short message. With
  `--dump`, `--shot` is not necessary, and the picture is written only when
  `--shot` names a file. The text is written when the moves stop and the
  options child has ended, so that it is the same each time.

`make check-xmb` runs `tests/xmb.sh`: each case runs `xmb` with SDL's
offscreen driver on the tree of the tests (`tests/tree`, machines with no
build), with kits that are shell scripts and games that are empty files,
and compares the text with `tests/xmb.txt`. It does not use the user's
display or configuration.

Not tested yet: the drags and the wheel (`--click` makes only presses), a
real gamepad, a real touch screen, and the window on a display (the tests
use SDL's offscreen driver).

### The Lisp UI

xmb's logic moves to Lisp, in steps. Each step moves one part, and its
test checks the lowered Lisp. The window, the input, the fonts and the
files stay in C. The Lisp reaches them only through `defhost`.

- `ui/package.lisp` and `ui/edit.lisp` are in the package `GUI.UI` and use
  the static subset of `docs/lisp.md`.
- `make xmb` builds `ctil0`, the C99 ctil of `tools/btil`, with the
  system's cc (in about 3 seconds). It then lowers core's `package`,
  `types`, `bits` and `host` files and the files of `ui/` to `ui.c`, with
  the prefix `gui`.
- `ui/xmbhost.h` declares the entries (`gui_ENTRY`) and the host
  functions (`gui_host_NAME`). `uihost.c` has the trap.
- `make check-ui` runs each entry over a table of cases
  (`tests/uitest.c`, `tests/ui.txt`). The answers come from the rules
  above, by hand.

Ported now:

- **edit.lisp**: `ed-next`, the next value of a setting while it changes.
  A number stops at its ends (Jobs at once, the Memory's sizes). A list of
  names goes round (the colours, the background). An on-off value turns
  on an odd step.

Next steps: the keys' routing (`nav`: dialog, edit, panel, column), the
motion (the springs of the bar and the column), and the layout of
RetroArch's legacy XMB. The state moves to Lisp structs, and C only draws
them.

## How a kit is built without CMake

The build's decisions stay in the build's own CMake files. The GUI runs those
files and does not copy any of them.

1. **The compiler.** `$CC`, or else `cc` from the `PATH`. Its `--version`
   gives the compiler ID (Clang, AppleClang or GNU) and the version that the
   CMake files test.
2. **Configure.** `cmk.c` reads the CMake language ([CMAKE]) and runs the
   top `CMakeLists.txt`. It starts with the cache that a first
   `cmake -S SRC -B OUT` would have, plus these settings:
   - `XSPE_MACHINE`
   - `XSPE_MODE`
   - `XSPE_VK_LIMITS` (`spec` by default)
   - `XSPE_MEDIA_HOST=none`
   - `XSPE_WITH_EXPLORE=ON` (the Explore tab runs `KIT --explore`)
   - `XSPE_ENABLE_TESTING=OFF`

   The files run as they do under CMake:
   - `src/files.cmake` picks the machine's areas and switches and writes
     `gen/build.lisp`.
   - `cmake/vklimits.cmake`, `hostcpu.cmake` and `hostgpu.cmake` write the
     build's Vulkan limits, the host CPU (`-march=native` and its cost
     model) and the GPU model into `<build>/gen`. `hostcpu.cmake` builds and
     runs its probe with `cc`.
   - `cmake/ps3.cmake` and the other font files fetch the stand-in fonts into
     the package cache (with `curl` or `fetch`).
   - `tools/ctil/CMakeLists.txt` and `cmake/kit.cmake` declare the targets
     and their custom commands.

   `execute_process` runs the commands those files call, and the log shows
   each one.
3. **Build.** `build.c` builds the target `kit` and what it depends on, as
   Ninja would. It handles these node types:
   - each C source of ctil and of the kit, compiled to an object with `cc`
     (with the `-MD` dependency lists, and with `ccache` when the CMake files
     find it);
   - ctil, linked;
   - the isel plan searches (`cmake/isplans.cmake`, run by this program as
     `cmake -P`);
   - `ctil --emit kit.c` over the machine's Lisp files;
   - the icon header, then the kit, linked.

   Up to `--jobs` commands run at once (by default, one for each CPU). A step
   is done again only when one of these changed: its command, an input's
   modification time, or a header in its dependency list. The stamps are in
   `<build>/gui/stamps`. A build with nothing changed starts no command.
4. **The kit.** `<build>/kit.<console>.<model>.<mode>`, named as
   `cmake/kit.cmake` names it (docs/run.md).

The program also stands in for the `cmake` binary: `CMAKE_COMMAND` is the
program itself. The build's own commands call `cmake -E env`, `-E copy`,
`-E make_directory` and the other `-E` commands, and `cmake -P` for the
plan searches and the icon.

### What still needs CMake

- **FFmpeg.** `cmake/ffmpeg.cmake` builds FFmpeg's decoders from
  `cpmfile.json`'s pins through CPM. That is a separate configure and build
  of another project, and the GUI leaves it out: it sets
  `XSPE_MEDIA_HOST=none`. A kit from the GUI has no MP3, ATRAC, AAC, H.264
  or JPEG decoders. A game that needs one refuses that codec by name.
- **The tests.** ctest and `XSPE_ENABLE_TESTING` are CMake's.
- **The generators** (`-DXSPE_REGEN=ON`, the `*_gen` targets). The window
  sets only the options listed in step 2, and the other options of
  `CMakeLists.txt` keep their defaults; `--build` takes them with `-D`.

The GUI's CMake reader can do what the build's files do. It is not a full
CMake: if a file uses a command the reader does not have, the run stops with
that command's name and its place, and the reader must be extended. Only the
target types the kit uses are built: executables, OBJECT and STATIC
libraries, and custom commands and targets.

## Files

| File | What it is |
|---|---|
| `gui.c` | The window and its tabs, the editor, the input, the program's options, and the children (the build, the explorer's kit) |
| `front.c`, `front.h` | What the front ends share: the program's path, the source tree and the build folder, the kits built, the children, `--build`, `--accuracy`, `--sync` and `--machine-options`; friendly accuracy presets (`Fast (HLE)` / `Balanced (MLE)` / `Accurate (LLE)`); and the shell of the SDL front ends: the consoles and kits, the games and their file extensions, the configuration, the build, source sync, a game and the options child, a file that a mode needs |
| `sync.c`, `sync.h` | Source-tree auto-clone into `src/` and fast-forward pull of `origin/main` via `libgit2` (`#ifdef XSPE_HAVE_LIBGIT2`), with an offline/no-libgit2 fallback for MS-DOS and minimal builds |
| `sdlfe.c`, `sdlfe.h` | The SDL parts of the SDL front ends: the canvas on the window, the file dialogs, the presses of `--shot`, the command line |
| `mopts.c`, `mopts.h` | A console's own options, read from its `define-machine-options` with the build's switches (`--machine-options MACHINE FEATURES` prints them) |
| `dumb.c` | The dumb GUI: its screens, the SDL 3 window and input, its options |
| `xmb.c` | The cross-bar GUI: its bar, column and panels, its pictures and background, its input |
| `metro.c`, `metro.h` | The dumb GUI's flat drawing with alpha, and its palette |
| `ftext.c`, `ftext.h` | The dumb GUI's letters: the system's FreeType, and the system's fonts through fontconfig or a list of paths |
| `icons.c`, `icons.h` | A game's icon from its kind (front.c has the kind of each file name extension), drawn with rectangles and letters |
| `plat.h` | What a back end gives the window: the screen, the events, the time |
| `xwin.c` | The X11 back end |
| `wwin.c` | The Windows back end: a Win32 window, the picture through GDI |
| `proc.c`, `proc.h` | The children: one interface, one code path for POSIX and one for Windows |
| `win/` | The POSIX headers and names that Windows' C library has not (`winport.c`) |
| `vga.c` | The MS-DOS back end: DJGPP, DPMI, VGA mode 13h, int 33h, int 16h |
| `spawn.c`, `spawn.h` | MS-DOS's way to run a command: `spawnvp` to its end, its output to a file |
| `voyager.c`, `voyager.h` | Voyager 1 in 3D, drawn by the CPU |
| `board.c`, `board.h` | The Kit manager's drawing of a machine's board |
| `asmhl.c`, `asmhl.h` | The highlighters: assembly (the Compiler Explorer) and Lisp (the Viewer) |
| `draw.c`, `draw.h`, `font.h` | Drawing into memory: Motif's shadows, frames, radio buttons and arrows, the letters, the small mode, the VGA palette, PPM |
| `mach.c`, `mach.h` | The consoles and their components, read from the tree; the board's parts; the kit's name |
| `cmk.c`, `cmk.h` | The CMake reader and `-P`/`-E` ([CMAKE]); SHA-512 for `file(SHA512)` ([FIPS180]) |
| `rx.c`, `rx.h` | CMake's regular expressions, with CMake's matching: the first alternative that matches wins, not the longest as in POSIX |
| `sexp.c`, `sexp.h` | Lisp read as data, for the Viewer and the ISA tab; the index of the tree's `def...` lines |
| `lgraph.c`, `lgraph.h` | The graph of a Lisp form: coalescing, kinds, layout, drawing, the legend ([CLHS]) |
| `isa.c`, `isa.h` | The ISA tab's reading of `src/isa/<isa>`: the definers, the encodings, the contents |
| `tests/` | `make check`: `regex.cmake` run by the GUI against `regex.txt`, which is what cmake 3.31.12 prints; `relpath.cmake` against `relpath.txt`, what cmake 4.5.1 prints for `file(RELATIVE_PATH)`; `proc.cmake` against `proc.txt`, what cmake prints for `execute_process` (its pipes, its status, a folder); `mopts.sh` against `mopts.txt`, the options read from the fixture `mopts/src/sys/t1/main.lisp` for three sets of switches; `options/`, the cache entries `cmake -LH` gives for nx, ps3 and n64 (`golden.sh` makes them), compared with `gui --options`. `make check-xmb`: `xmb.sh` against `xmb.txt`, the cross-bar GUI on the tree `tree/` |
| `build.c`, `build.h` | The configure, the build graph and its jobs |
| `modules/` | The CMake modules the build includes (`CheckCCompilerFlag`, `CheckIncludeFile`), written for the reader |
| `fontgen.c` | Makes `font.h` from the misc-fixed PCF files |
| `Makefile` | POSIX make: `gui`, `dumb`, `dos`, `check`, `fonts` |
