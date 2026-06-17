# Counter — Slint shell

Desktop shell for the shared Crux counter using [Slint](https://slint.dev/).

## Requirements

- Rust toolchain (see workspace `rust-version` in the parent `Cargo.toml`).

## Run

From this directory (standalone crate with its own `Cargo.lock`):

```sh
cargo run
```

Or: `just run` after `just doctor`.

## Notes

The Cargo package name is **`slint-counter`** (the binary is `slint-counter`); the directory is **`slint/`**.

This crate is **excluded** from the parent `examples/counter` workspace so it keeps an isolated dependency graph (same pattern as `native-dioxus` and `gpui`).

The UI lives in `ui/counter.slint`; `build.rs` invokes `slint-build` to generate the Rust bindings consumed via `slint::include_modules!()`.
