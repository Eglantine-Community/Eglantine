/* statethr.c - tests/lower/statethr.lisp: the PS3's save state written and read back in the test's directory */
#include <stdio.h>
#include <stdlib.h>

#include "unix.h"
#include "setting.h" /* the run's settings: LOAD_STATE set here as the run sets one */

void CTIL_N(host_test_save)(void)
{
	CTIL_N(setting_put)("LOAD_STATE", NULL, "statethr.st");
	printf("saved: %d\n", (int)CTIL_N(host_state_save)());
}

void CTIL_N(host_test_load)(void)
{
	CTIL_N(setting_put)("LOAD_STATE", NULL, "statethr.st");
	printf("loaded: %d\n", (int)CTIL_N(host_state_load)());
}
