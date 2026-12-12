# Advent of Code 2026

Advent of Code 2026 solutions in Zig, following TigerBeetle's [TigerStyle](https://github.com/tigerbeetle/tigerbeetle/blob/main/docs/TIGER_STYLE.md).

## Run locally

Use Zig 0.14.1. Put your puzzle input in `inputs/01.txt` and run the binary with the day number.

```sh
zig build
./zig-out/bin/aoc 01 < inputs/01.txt
zig build test --summary all
```

Day 01 solves both parts. The runner prints one answer per implemented part, in order. The runner reports errors on stderr and exits with status 1.

## Add a day

1. Create a day module in `src/days/` and register its `solve` function in the switch in `src/main.zig`.
2. Take a read-only input slice in `solve` and return Part 1 and, when implemented, Part 2. Answers use signed 64-bit integers.
3. Put the day's example and real-input tests next to the solver. Reference the day module in the root test block so Zig discovers them.

## Memory budget

The runner reserves 1 MiB plus one overflow byte for stdin and 4 KiB for argument
storage. Large buffers live outside the stack. Only one solver runs per process,
so Days 01 and 04 share a single scratch area:

- Day 01: 524,288 `i64` IDs (4 MiB). Each ID needs at least one digit and a
  separator, except that the last separator is optional.
- Day 04: up to 1 MiB of joined barcode data. Joining lines only removes bytes.

For a new solver that needs large temporary storage, define a fixed-size `Scratch`
type, add it to the runner's union, and pass `*Scratch` to `solve`. The largest
member determines the scratch budget. Only read data written by the current call.

## Regression tests

Each solved part should have two checks through the day's `solve` function.

- **Published example.** Keep the example inline in the test and assert the answer given in the puzzle. This test runs in every checkout.
- **Real puzzle input.** Read `inputs/NN.txt` and assert the answers accepted by Advent of Code or verified independently. Keep the expected answers in the test and the input in the Git-ignored `inputs/` directory.

The real-input test skips when the input file is missing. To verify a refactor against real data, put the original input in place and run `zig build test --summary all`. Check the summary for skips. If you use a different account's input, its expected answers need to match that input.

Day 01 also runs 256 seeded inventories through the solver and compares the results with a reference that counts IDs in a hash map. The tests cover shuffled records and ties at the selection cutoff. To replay a failure, call `check_inventory_seed` with the reported seed in place of the test loop.

## Project conventions

- Name limits and check them at the boundary. The runner caps input at 1 MiB and uses fixed storage. Pick explicit limits for any puzzle scratch space.
- Keep I/O in the runner. Solvers operate on their input and return answers or errors.
- Return errors for malformed input and use assertions for programmer invariants.
- Use explicit integer widths for puzzle data and `usize` for slice indexing. Keep safety checks enabled with `ReleaseSafe` when benchmarking.
