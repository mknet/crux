# Embedded support (`embedded` feature)

Crux’s default runtime targets phones, desktop, and Web (`std`, async [`Command`](https://docs.rs/crux_core/latest/crux_core/command/struct.Command.html), FFI [`Bridge`](https://docs.rs/crux_core/latest/crux_core/bridge/struct.Bridge.html)).

For microcontrollers, use the separate **`embedded`** module: `#![no_std]` + `alloc`, synchronous effects, same [`App`](https://docs.rs/crux_core/latest/crux_core/trait.App.html) trait and [`Core::process_event`](https://docs.rs/crux_core/latest/crux_core/struct.Core.html#method.process_event) / [`view`](https://docs.rs/crux_core/latest/crux_core/struct.Core.html#method.view) API.

## Cargo.toml

```toml
crux_core = { version = "0.18", default-features = false, features = ["embedded", "crux_macros"] }
```

Do **not** enable `std` and `embedded` together.

## Application code

Unchanged from the std path:

```rust
impl App for MyApp {
    fn update(&self, event: Event, model: &mut Model) -> Command<Effect, Event> {
        // ...
        render()
    }
    fn view(&self, model: &Model) -> ViewModel { /* ... */ }
}
```

## Example

[examples/counter/nucleo-f303re](../examples/counter/nucleo-f303re) — STM32F303RE (NUCLEO-F303RE).

## Host tests

```bash
cargo test --no-default-features --features embedded embedded
```
