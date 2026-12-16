/* SPDX-License-Identifier: GPL-3.0-or-later
   climain.c: the Android app's program for its builds, options and syncs, lib/<abi>/libxspe_cli.so (tools/dist/dist.sh):
   xmb.c's main, which dist.sh renames xspe_gui_main for the app, as a program of its own. The app (libmain.so in
   app_process) cannot run itself again; it runs this one from its native library folder, the one folder an app may
   run programs from (tools/gui/front.c, self_path), with the command line it gave its own children. */
int xspe_gui_main(int argc, char **argv);

int main(int argc, char **argv)
{
	return xspe_gui_main(argc, argv);
}
