# SPDX-License-Identifier: GPL-3.0-or-later
# make check: accuracy preset -> CMake option mapping across single-mode and multi-mode machines,
# read declaratively from src/sys/<machine>/machine.cmake.
# sh tests/accuracy.sh ./kitcli (from tools/gui)
for args in \
	"nx" \
	"nx hle" \
	"nx mle" \
	"nx lle" \
	"ps3" \
	"ps3 mle" \
	"n64 lle" \
	"ps1" \
	"xbox" \
	"q35"
do
	echo "== $args"
	# shellcheck disable=SC2086
	"$1" --src ../.. --accuracy $args
done
for bad in "ps1 lle" "ps3 lle" "xbox hle" "q35 hle"; do
	echo "== bad: $bad"
	# shellcheck disable=SC2086
	"$1" --src ../.. --accuracy $bad && exit 1
done
exit 0
