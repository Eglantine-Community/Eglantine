# SPDX-License-Identifier: GPL-3.0-or-later
# tools/gui: xspe's kit builder (README.md). POSIX make and the system's cc; X11 from its usual places.
#   make            the program, ./gui (its window is deprecated: xmb replaces it; its tools stay)
#   make kitcli     the tools of the command line without a window (cli.c): --build, --options, --list, ...
#   make check      the tests (tests/: the regular expressions and file(RELATIVE_PATH) against cmake's answers,
#                   a machine's options read from its description)
#   make fonts      font.h again from the misc-fixed PCF files (fontgen.c says which)
#   make dos        gui.exe, the program for MS-DOS under a DPMI host, with DJGPP's cross compiler (vga.c)
#   make check-xmb  the cross-bar GUI's tests (tests/xmb.sh), with SDL's offscreen driver
#   make check-ui   xmb's Lisp logic (ui/*.lisp, lowered by ctil) against tests/ui.txt
#   make dumb       the dumb GUI, ./dumb (deprecated: xmb replaces it): SDL 3 and FreeType through pkg-config, fontconfig when it is there
#   make xmb        the cross-bar GUI, ./xmb: as dumb, the same shell (front.c, sdlfe.c), its own look
#   make win        w64/gui.exe for Windows with MinGW-w64 (WINCC): the Win32 window (wwin.c), CreateProcess
#   make win-dumb   w64/dumb.exe for Windows: WINPKG names a pkg-config that finds SDL 3 and FreeType for MinGW
CC = cc
CFLAGS = -std=c99 -O2 -g -Wall -Wextra -Wno-unused-parameter
X11INC = -I/usr/local/include -I/usr/X11R6/include -I/opt/X11/include
X11LIB = -L/usr/local/lib -L/usr/X11R6/lib -L/opt/X11/lib -lX11
CORE = front.o build.o cmk.o mach.o rx.o sexp.o mopts.o proc.o sync.o
# the tools of the command line (cli.c): in kitcli and in xmb
CLIOBJS = cli.o isa.o
OBJS = gui.o $(CORE) cli.o draw.o voyager.o asmhl.o board.o lgraph.o isa.o xwin.o
SRCS = gui.c front.c build.c cmk.c proc.c sync.c draw.c mach.c rx.c voyager.c asmhl.c board.c sexp.c mopts.c lgraph.c isa.c cli.c
DOSSRCS = $(SRCS) vga.c spawn.c
DJGPP = i586-pc-msdosdjgpp-gcc
FONTDIR = /usr/local/share/fonts/misc
PKG_CONFIG = pkg-config
USE_LIBGIT2 = auto
RSVG = rsvg-convert
DUMBOBJS = dumb.o sdlfe.o $(CORE) draw.o metro.o ftext.o icons.o
XMBOBJS = xmb.o ui.o uihost.o sdlfe.o $(CORE) $(CLIOBJS) draw.o metro.o ftext.o icons.o
# xmb's logic in Lisp (ui/, the static subset, README.md "The Lisp UI"): ctil0, the C99 ctil of tools/btil built
# with this cc, lowers it to ui.c with the prefix gui; its host calls are in ui/xmbhost.h, its trap in uihost.c
BTIL = ../btil/src
BTILSRCS = $(BTIL)/main.c $(BTIL)/obj.c $(BTIL)/names.c $(BTIL)/ival.c $(BTIL)/reader.c $(BTIL)/print.c \
	$(BTIL)/eval.c $(BTIL)/builtin.c $(BTIL)/lower.c $(BTIL)/engine.c $(BTIL)/worker.c $(BTIL)/pool.c \
	$(BTIL)/prof.c $(BTIL)/digest.c $(BTIL)/runcache.c $(BTIL)/engines0.c $(BTIL)/paths.c
CTILRT = ../ctil/resolute/common
UILISP = ../../src/core/package.lisp ../../src/core/types.lisp ../../src/core/bits.lisp ../../src/core/host.lisp \
	ui/package.lisp ui/edit.lisp

all: gui

gui: $(OBJS)
	$(CC) $(CFLAGS) -o gui $(OBJS) $(X11LIB) \
		`test "$(USE_LIBGIT2)" != 0 && $(PKG_CONFIG) --exists libgit2 && $(PKG_CONFIG) --libs libgit2` -lm

gui.o: gui.c port.h front.h sync.h build.h cmk.h draw.h mach.h asmhl.h voyager.h plat.h board.h sexp.h lgraph.h isa.h
	$(CC) $(CFLAGS) -c gui.c
front.o: front.c port.h front.h sync.h build.h cmk.h mach.h spawn.h mopts.h proc.h
	$(CC) $(CFLAGS) -DGUI_SRC=\"`cd ../.. && pwd`\" -c front.c
sync.o: sync.c port.h sync.h
	$(CC) $(CFLAGS) `test "$(USE_LIBGIT2)" != 0 && $(PKG_CONFIG) --exists libgit2 && echo -DXSPE_HAVE_LIBGIT2 && $(PKG_CONFIG) --cflags libgit2` -c sync.c
build.o: build.c port.h build.h cmk.h mach.h proc.h
	$(CC) $(CFLAGS) -DGUI_SRC=\"`cd ../.. && pwd`\" -c build.c
cmk.o: cmk.c port.h cmk.h rx.h proc.h
	$(CC) $(CFLAGS) -c cmk.c
draw.o: draw.c port.h draw.h font.h
	$(CC) $(CFLAGS) -c draw.c
rx.o: rx.c port.h rx.h
	$(CC) $(CFLAGS) -c rx.c
voyager.o: voyager.c port.h voyager.h draw.h
	$(CC) $(CFLAGS) -c voyager.c
asmhl.o: asmhl.c port.h asmhl.h
	$(CC) $(CFLAGS) -c asmhl.c
mach.o: mach.c port.h mach.h cmk.h
	$(CC) $(CFLAGS) -c mach.c
board.o: board.c port.h board.h draw.h mach.h
	$(CC) $(CFLAGS) -c board.c
sexp.o: sexp.c port.h sexp.h cmk.h
	$(CC) $(CFLAGS) -c sexp.c
mopts.o: mopts.c port.h mopts.h sexp.h cmk.h
	$(CC) $(CFLAGS) -c mopts.c
proc.o: proc.c port.h proc.h
	$(CC) $(CFLAGS) -c proc.c
isa.o: isa.c port.h isa.h sexp.h cmk.h
	$(CC) $(CFLAGS) -c isa.c
lgraph.o: lgraph.c port.h lgraph.h sexp.h draw.h cmk.h
	$(CC) $(CFLAGS) -c lgraph.c
xwin.o: xwin.c port.h plat.h draw.h
	$(CC) $(CFLAGS) $(X11INC) -c xwin.c

dumb: $(DUMBOBJS)
	$(CC) $(CFLAGS) -o dumb $(DUMBOBJS) `$(PKG_CONFIG) --libs sdl3 freetype2` \
		`$(PKG_CONFIG) --exists fontconfig && $(PKG_CONFIG) --libs fontconfig` \
		`test "$(USE_LIBGIT2)" != 0 && $(PKG_CONFIG) --exists libgit2 && $(PKG_CONFIG) --libs libgit2` -lm

xmb: $(XMBOBJS)
	$(CC) $(CFLAGS) -o xmb $(XMBOBJS) `$(PKG_CONFIG) --libs sdl3 freetype2` \
		`$(PKG_CONFIG) --exists fontconfig && $(PKG_CONFIG) --libs fontconfig` \
		`test "$(USE_LIBGIT2)" != 0 && $(PKG_CONFIG) --exists libgit2 && $(PKG_CONFIG) --libs libgit2` -lm

xmb.o: xmb.c port.h front.h proc.h cmk.h mach.h draw.h metro.h ftext.h icons.h mopts.h sdlfe.h ui/xmbhost.h
	$(CC) $(CFLAGS) `$(PKG_CONFIG) --cflags sdl3` -c xmb.c
dumb.o: dumb.c port.h front.h cmk.h mach.h draw.h metro.h ftext.h icons.h mopts.h sdlfe.h proc.h
	$(CC) $(CFLAGS) `$(PKG_CONFIG) --cflags sdl3` -c dumb.c
ctil0: $(BTILSRCS)
	$(CC) -std=c99 -O1 -w -I$(CTILRT) -DCTIL_PRELUDE=\"$$PWD/../ctil/lisp/prelude.lisp\" \
		-DCTIL_CLSYMS=\"$$PWD/../ctil/lisp/clsyms.lisp\" -o ctil0 $(BTILSRCS) -lm -lpthread
ui.c: ctil0 $(UILISP) ui/xmbhost.h
	./ctil0 --emit ui.c --prefix gui -R ui/xmbhost $(UILISP)
ui.o: ui.c
	$(CC) -std=c99 -O2 -w -I$(CTILRT) -c ui.c
uihost.o: uihost.c ui/xmbhost.h
	$(CC) $(CFLAGS) -c uihost.c
uitest: tests/uitest.c ui.o uihost.o
	$(CC) $(CFLAGS) -I. -o uitest tests/uitest.c ui.o uihost.o -lm
kitcli: kitcli.o $(CORE) $(CLIOBJS)
	$(CC) $(CFLAGS) -o kitcli kitcli.o $(CORE) $(CLIOBJS) \
		`test "$(USE_LIBGIT2)" != 0 && $(PKG_CONFIG) --exists libgit2 && $(PKG_CONFIG) --libs libgit2` -lm
kitcli.o: kitcli.c port.h cli.h front.h
	$(CC) $(CFLAGS) -c kitcli.c
cli.o: cli.c port.h cli.h cmk.h front.h isa.h mach.h
	$(CC) $(CFLAGS) -c cli.c
metro.o: metro.c port.h metro.h draw.h
	$(CC) $(CFLAGS) -c metro.c
xspe_icon.h: ../../dist/mascot.svg
	@if command -v $(RSVG) >/dev/null 2>&1; then \
		$(RSVG) -w 256 -h 256 ../../dist/mascot.svg | \
		od -An -tx1 -v | \
		awk 'BEGIN { print "/* dist/mascot.svg drawn at 256x256 as PNG */"; print "static const unsigned char xspe_icon_png[] = {" } \
		     { for (i = 1; i <= NF; i++) printf "0x%s,", $$i; print "" } \
		     END { print "};" }' > xspe_icon.h.tmp && mv xspe_icon.h.tmp xspe_icon.h; \
	else \
		rm -f xspe_icon.h; \
	fi

sdlfe.o: sdlfe.c port.h sdlfe.h cli.h front.h cmk.h draw.h ftext.h mopts.h mach.h proc.h xspe_icon.h
	$(CC) $(CFLAGS) `$(PKG_CONFIG) --cflags sdl3` `test -f xspe_icon.h && echo -DGUI_HAVE_ICON` -c sdlfe.c
ftext.o: ftext.c port.h ftext.h metro.h draw.h
	$(CC) $(CFLAGS) `$(PKG_CONFIG) --cflags freetype2` \
		`$(PKG_CONFIG) --exists fontconfig && echo -DHAVE_FC && $(PKG_CONFIG) --cflags fontconfig` -c ftext.c
icons.o: icons.c port.h icons.h front.h ftext.h metro.h draw.h
	$(CC) $(CFLAGS) -c icons.c

dos: gui.exe

# Windows: one code path for each system, chosen when it is compiled (proc.c, wwin.c, win/winport.c); win/ holds
# the POSIX headers that Windows' C library has not
WINCC = x86_64-w64-mingw32-gcc
WINPKG = x86_64-w64-mingw32-pkg-config
WINSRCS = gui.c front.c build.c cmk.c proc.c sync.c mach.c rx.c sexp.c mopts.c draw.c voyager.c asmhl.c board.c \
	lgraph.c isa.c wwin.c win/winport.c
WINCORE = front.c build.c cmk.c proc.c sync.c mach.c rx.c sexp.c mopts.c cli.c isa.c win/winport.c
WINFLAGS = $(CFLAGS) -Iwin -DGUI_SRC=\"\"

win: w64/gui.exe

w64/gui.exe: $(WINSRCS) *.h win/*.h win/sys/*.h
	mkdir -p w64
	$(WINCC) $(WINFLAGS) `test "$(USE_LIBGIT2)" != 0 && $(WINPKG) --exists libgit2 && echo -DXSPE_HAVE_LIBGIT2 && $(WINPKG) --cflags libgit2` \
		-o w64/gui.exe $(WINSRCS) \
		`test "$(USE_LIBGIT2)" != 0 && $(WINPKG) --exists libgit2 && $(WINPKG) --libs libgit2` -lgdi32 -luser32 -lm

win-dumb: w64/dumb.exe

w64/dumb.exe: dumb.c sdlfe.c draw.c metro.c ftext.c icons.c $(WINCORE) *.h win/*.h win/sys/*.h
	mkdir -p w64
	$(WINCC) $(WINFLAGS) `$(WINPKG) --cflags sdl3 freetype2` \
		`test "$(USE_LIBGIT2)" != 0 && $(WINPKG) --exists libgit2 && echo -DXSPE_HAVE_LIBGIT2 && $(WINPKG) --cflags libgit2` \
		-o w64/dumb.exe dumb.c sdlfe.c draw.c metro.c ftext.c icons.c $(WINCORE) \
		`$(WINPKG) --libs sdl3 freetype2` \
		`test "$(USE_LIBGIT2)" != 0 && $(WINPKG) --exists libgit2 && $(WINPKG) --libs libgit2` -lm

win-xmb: w64/xmb.exe

w64/xmb.exe: xmb.c sdlfe.c draw.c metro.c ftext.c icons.c $(WINCORE) *.h win/*.h win/sys/*.h
	mkdir -p w64
	$(WINCC) $(WINFLAGS) `$(WINPKG) --cflags sdl3 freetype2` \
		`test "$(USE_LIBGIT2)" != 0 && $(WINPKG) --exists libgit2 && echo -DXSPE_HAVE_LIBGIT2 && $(WINPKG) --cflags libgit2` \
		-o w64/xmb.exe xmb.c sdlfe.c draw.c metro.c ftext.c icons.c $(WINCORE) \
		`$(WINPKG) --libs sdl3 freetype2` \
		`test "$(USE_LIBGIT2)" != 0 && $(WINPKG) --exists libgit2 && $(WINPKG) --libs libgit2` -lm

gui.exe: $(DOSSRCS) spawn.h port.h front.h sync.h plat.h build.h cmk.h draw.h font.h mach.h asmhl.h voyager.h rx.h board.h sexp.h lgraph.h isa.h
	$(DJGPP) $(CFLAGS) -U__STRICT_ANSI__ -march=i486 -o gui.exe $(DOSSRCS) -lm

fontgen: fontgen.c
	$(CC) $(CFLAGS) -o fontgen fontgen.c

fonts: fontgen
	gzip -dc $(FONTDIR)/7x13B-ISO8859-1.pcf.gz > fontgen.b.pcf
	gzip -dc $(FONTDIR)/6x13-ISO8859-1.pcf.gz > fontgen.r.pcf
	gzip -dc $(FONTDIR)/5x8-ISO8859-1.pcf.gz > fontgen.s.pcf
	./fontgen bold fontgen.b.pcf regular fontgen.r.pcf small fontgen.s.pcf > font.h
	rm -f fontgen.b.pcf fontgen.r.pcf fontgen.s.pcf

check: kitcli
	./kitcli -P tests/regex.cmake 2>&1 | diff - tests/regex.txt && echo 'regex: the same as cmake'
	./kitcli -P tests/relpath.cmake 2>&1 | diff - tests/relpath.txt && echo 'relpath: the same as cmake'
	./kitcli -P tests/proc.cmake 2>&1 | grep -v '^\$$ ' | diff - tests/proc.txt && echo 'proc: execute_process the same as cmake'
	sh tests/mopts.sh ./kitcli 2>&1 | diff - tests/mopts.txt && echo 'machine options: read from the description as wanted'
	sh tests/accuracy.sh ./kitcli 2>&1 | diff - tests/accuracy.txt && echo 'accuracy presets: mode and relaxation CMake options match'
	sh tests/sync.sh ./kitcli && echo 'sync: libgit2 local bare repo clone/pull/dirty/offline tests passed'
	@for m in nx ps3 n64; do \
		./kitcli --options $$m --out $${TMPDIR:-/tmp}/gui-check-$$m 2>/dev/null | sh tests/options/strip.sh | \
			diff tests/options/$$m.lh - || exit 1; \
	done; echo 'options: the same as cmake -LH for nx, ps3 and n64'

# the cross-bar GUI with SDL's offscreen driver on the tree of the tests (tests/xmb.sh): what each case shows
check-xmb: xmb
	sh tests/xmb.sh ./xmb 2>&1 | diff -u tests/xmb.txt - && echo 'xmb: each case shows what tests/xmb.txt says'

# xmb's Lisp logic, lowered: each entry over a table of cases (tests/uitest.c)
check-ui: uitest
	./uitest | diff -u tests/ui.txt - && echo 'ui: each entry gives what tests/ui.txt says'

clean:
	rm -f gui gui.exe dumb xmb fontgen xspe_icon.h $(OBJS) $(DUMBOBJS) xmb.o ui.o uihost.o ui.c ctil0 uitest
	rm -rf w64
