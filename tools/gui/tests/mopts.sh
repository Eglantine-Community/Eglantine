# SPDX-License-Identifier: GPL-3.0-or-later
# make check: a machine's options as the GUI reads them from its description (mopts.c), on the fixture
# tests/mopts/src/sys/t1/main.lisp, for three sets of switches; then a machine with no main.lisp.
# sh tests/mopts.sh ./kitcli (from tools/gui)
for f in "hle services" "devices" "devices voodoo"; do
	echo "== $f"
	"$1" --src tests/mopts --machine-options t1 "$f"
done
echo "== none"
"$1" --src tests/mopts --machine-options none x
