/* SPDX-License-Identifier: AGPL-3.0-only */
/* BIOS boot loader ABI in NetBSD 11.1 i386/stand/lib/libi386.h. */
typedef void (*callback)(void);
extern int __real_exec_netbsd(const char *, unsigned long, int, int, callback);
extern void __real_twiddle(void);
extern void fc_begin(void), fc_pulse(void), fc_end(void);
int __wrap_exec_netbsd(const char *, unsigned long, int, int, callback);
void __wrap_twiddle(void);

static callback finish;
static int loading;

static void
done(void)
{
    loading = 0;
    fc_end();
    if (finish)
        finish();
}

void
__wrap_twiddle(void)
{
    if (loading)
        fc_pulse();
    __real_twiddle();
}

int
__wrap_exec_netbsd(const char *path, unsigned long addr, int flags,
    int floppy, callback handoff)
{
    int result;

    finish = handoff;
    fc_begin();
    loading = 1;
    result = __real_exec_netbsd(path, addr, flags, floppy, done);
    /* A successful load transfers control to the kernel. */
    if (loading) {
        loading = 0;
        fc_end();
    }
    return result;
}
