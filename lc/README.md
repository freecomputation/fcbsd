# lc — Linux Communicator

**Status** — proposed interface. The current installer does not include lc or a Linux guest.

The first goal is to run a Linux command from an FCBSD terminal. FCBSD remains the host and owns the terminal. A separate Linux guest supplies the Linux kernel, libraries and applications.

## Proposed first command

```sh
printf 'one\ntwo\n' | lc run wc -l
```

The guest should count two lines, return the result over standard output and exit successfully. The host should receive the program's exit status. Use a second test with a Linux-only executable to verify where the command ran.

## First implementation

1. Start a small Linux guest on demand using an isolated local transport. The X200 test must measure cold start, idle memory and the cost of a command.
2. Pass the program name and arguments separately. Map approved programs to executables in the guest. Run them as an ordinary guest user. Do not interpolate arguments into shell commands.
3. Stream input, output and diagnostics separately. Pass through exit status and cancellation. If the guest is unavailable, report it without starting a host command of the same name.
4. Test argument boundaries, empty input, large streams, nonzero exits, interrupted commands and guest restarts. Keep the host home directory and network private by default.

Graphical windows, audio and selected file sharing are later work. The first milestone covers terminal programs only.
