# tiny2048

Minimal 16-bit x86 boot sector 2048 game.

This project is stage1-only and boots directly into VGA text mode to print a
small hello world message.

## Requirements

- `qemu-system-i386`
- `fasm` or Docker

## Build

```sh
make build
```

## Run

```sh
make run # Run with QEMU's default graphical interface
make cli # Run winth QEMU's non-graphical CLI interface
```

Generated files are written to `build/`.

`utils/fasm.sh` uses native `fasm` when available and otherwise falls back to a
small Docker image built from `docker/Dockerfile`.
