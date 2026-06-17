# native-dioxus

Counter example using [Dioxus](https://dioxuslabs.com/) **desktop** renderer: Rust runs natively, UI is drawn in a system **WebView** (Wry), same Crux `shared` core as `web-dioxus/`.

This crate is **not** in the `examples/counter` workspace (it has its own `Cargo.lock`) so it does not fight the Tauri shell over `webkit2gtk` versions on Linux.

## Commands

From this directory:

```sh
just doctor   # cargo + dx
just check
just run      # cargo run — opens the native window
just build    # cargo build --release
just serve    # dx serve --platform desktop (hot reload; needs working `dx`)
```

Packaging with `dx build` depends on your installed `dioxus-cli` version; `cargo run` / `cargo build` always use the same code path.
