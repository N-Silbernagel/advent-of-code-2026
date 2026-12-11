# Advent of Code 2026

Advent of Code solutions in Zig, following [TigerStyle](https://github.com/tigerbeetle/tigerbeetle/blob/main/docs/TIGER_STYLE.md).

## Run locally

Use Zig 0.14.1. Put your puzzle input in `inputs/01.txt` and run the binary with the day number.

```sh
zig build
./zig-out/bin/aoc 01 < inputs/01.txt
zig build test
```

Day 01 is registered as a stub. Once implemented, it prints the two answers on separate lines, in part order. The runner reports errors on stderr and exits with status 1.

## Add a day

1. Copy `src/days/day01.zig` to a new day file and register its `solve` function in the switch in `src/main.zig`.
2. Take a read-only input slice in `solve` and return both answers. The shared result currently uses signed 64-bit integers.
3. Put tests for the published examples next to the solver and reference the day module in the root test block so Zig discovers them.

## Project conventions

- Name limits and check them at the boundary. The runner caps input at 1 MiB and uses fixed storage. Pick explicit limits for any puzzle scratch space.
- Keep I/O in the runner. Solvers operate on their input and return answers or errors.
- Return errors for malformed input and use assertions for programmer invariants.
- Use explicit integer widths for puzzle data and `usize` for slice indexing. Keep safety checks enabled with `ReleaseSafe` when benchmarking.
