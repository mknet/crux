# Counter on NUCLEO-F303RE

Firmware für das [NUCLEO-F303RE](https://www.st.com/en/evaluation-tools/nucleo-f303re.html) mit dem gemeinsamen Crux-Counter (`shared`, Feature **`embedded`**).

Architektur, Speicherstrategie, Risiken und Production-Checkliste: **[`../EMBEDDED.md`](../EMBEDDED.md)**.

Build- und Deploy-Workflow ist an `mk/embedded/stm32` angelehnt (`just deploy`, Docker auf macOS, `st-flash`).

## Voraussetzungen

- Rust: `rustup target add thumbv7em-none-eabihf`
- **Deploy:** `arm-none-eabi-objcopy`, [st-flash](https://github.com/stlink-org/stlink)
- **macOS-Build:** Docker (GNU-Linker-Workaround)
- **macOS-Toolchain (optional, Host-Build):** `brew install arm-none-eabi-gcc` und Pfad in `bin/arm-none-eabi-gcc` prüfen

## Flashen

```bash
cd examples/counter/nucleo-f303re
just deploy
```

Baut per Docker (Repo-Root wird gemountet wegen `shared` / `crux_core`) und schreibt die Firmware mit `st-flash` nach `0x08000000`.

## Erfolg prüfen

### USB-Seriell (empfohlen)

```bash
just serial
# Beenden: quit + Enter, oder: just serial-stop
# Port belegt (Resource busy): just serial-stop  oder  just serial-force
```

Voraussetzung: `pip install pyserial` (für `miniterm`).

Nach dem Start erscheinen Banner und `Count is: …` bei jedem Update.

| Eingabe | Crux-Event |
|---------|------------|
| **B1** (blauer Button) | `Increment` |
| Seriell `i` | `Increment` |
| Seriell `d` | `Decrement` |
| Seriell `r` | `Reset` |

**B2** (schwarzer Button) ist **Reset** der MCU (ST-Dokumentation), kein App-Event.

### LED LD2 (grün, PA5)

Leuchtet, wenn der Zähler **gerade** ist (`0`, `2`, …).

## Nur bauen

```bash
just build
# Binary: target/thumbv7em-none-eabihf/release/nucleo-f303re
```

Host-Build ohne Docker (wenn `bin/arm-none-eabi-gcc` passt):

```bash
cargo build --release
```
