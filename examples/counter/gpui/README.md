# Counter — GPUI shell

Desktop shell for the shared Crux counter using [GPUI](https://gpui.rs/) (GPU-accelerated UI).

## Requirements

- Rust toolchain (see workspace `rust-version` in the parent `Cargo.toml`).
- **macOS:** Xcode and a working Metal toolchain so GPUI’s build script can compile shaders. If `cargo build` fails with a Metal shader error, install/update Xcode command-line tools and open Xcode once to accept the license.
- **Linux:** GPUI supports Linux; follow GPUI’s platform notes for GPU drivers and dependencies.

## Run

From this directory (standalone crate with its own `Cargo.lock`):

```sh
cargo run
```

Or: `just run` after `just doctor`.

## Notes

The Cargo package name is **`gpui-counter`** (the binary is `gpui-counter`); the directory is **`gpui/`**.

This crate is **excluded** from the parent `examples/counter` workspace so it keeps an isolated dependency graph (same pattern as `native-dioxus`).
