# lc — Linux Communicator

Project repository — [freecomputation/lc](https://github.com/freecomputation/lc)

**Status** — proposed interface. The current installer does not include lc or a Linux guest.

Linux Communicator (lc) is a command-line bridge for running Linux applications from BSD systems. The first targets are FCBSD and NetBSD-CS. The BSD host manages the terminal and shell pipelines. A Linux guest runs the application with its own kernel and libraries.

## Proposed first command

```sh
printf 'one\ntwo\n' | lc run wc -l
```

The guest should count two lines, return the result over standard output and exit successfully. The host should receive the program's exit status. Use a second test with a Linux-only executable to verify where the command ran.

## First implementation

1. Start a small Linux guest on demand using an isolated local transport. Run the same test suite on both BSD hosts. The X200 test must measure cold start, idle memory and the cost of a command.
2. Pass the program name and arguments separately. Map approved programs to executables in the guest. Run them as an ordinary guest user. Do not interpolate arguments into shell commands.
3. Stream input, output and diagnostics separately. Pass through exit status and cancellation. If the guest is unavailable, report it without starting a host command of the same name.
4. Test argument boundaries, empty input, large streams, nonzero exits, interrupted commands and guest restarts. Keep the host home directory and network private by default.

Graphical windows, audio and selected file sharing are later work. The first milestone covers terminal programs only.
