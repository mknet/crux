# Crux Embedded — Stand, Risiken, Production, Ausblick

Dieses Dokument fasst zusammen, **wie** der Crux-Counter auf dem NUCLEO-F303RE und in `crux_core` für Embedded (`no_std`) umgesetzt ist, **welche Risiken** bestehen, **was** vor einem Produktiveinsatz noch zu tun wäre und **welche Wege** sich am Horizont abzeichnen.

Zielgruppe: Team, das das Demo versteht, es erweitert oder Richtung IoT / RTOS / Netzwerk geht.

---

## Kurzfassung

| Aspekt | Unsere Lösung |
|--------|----------------|
| Speicherstrategie | **Kein Heap im Laufzeitpfad** — Allocation ist ein Fehler (`PanicAlloc`), nicht etwas, das man „managed“ |
| Runtime-Queues | **`heapless`** mit fester Kapazität (`QUEUE_CAPACITY = 8`) |
| Core-Architektur | **`core/` als Basis**, `core/embedded/` nur für synchronen `Command` + `Core` (`RefCell`) |
| Capabilities im Demo | Nur **`resolves_never`** (z. B. `render`) — keine `Box<dyn FnOnce>` im aktiven Pfad |
| App-Daten | Embedded: **`isize` statt `String`**, kein `format!` in `view()` |
| Produktions-Heap (TLSF) | **Nicht** umgesetzt — bewusst für deterministisches Demo |
| Watchdog / panic-reset | **Nicht** umgesetzt — aktuell `panic-halt` |

---

## Philosophie: „Allocation ist ein Bug“

Klassische Embedded-Beratung empfiehlt oft einen **deterministischen Heap** (z. B. TLSF), OOM-Recovery und schlanke Typen.

Für den Counter und die aktuelle `crux_core`-Embedded-Runtime haben wir den **Hardcore-Weg** gewählt:

- Dynamische Allokation (`alloc`) im App- und Core-Hot-Path **vermeiden**.
- Jede **versehentliche** Allokation **sofort** abbrechen (`PanicAlloc` → `panic-halt`).
- Wo Crux intern Listen braucht: **`heapless`** mit **festem** Maximum, Überlauf = **Panic** (kein stiller OOM, keine Fragmentierung).

Das ist für **sicherheitskritische / hochzuverlässige** Systeme ein gangbarer Goldstandard, solange die App bewusst klein bleibt und keine asynchronen Rückkanäle mit `Box`-Callbacks braucht.

---

## Was wir umgesetzt haben

### 1. `crux_core`: Embedded-Feature und Modulstruktur

- Feature **`embedded`** (mutually exclusive mit **`std`**): `default-features = false`, `features = ["embedded", …]`.
- Physische Struktur: Laufzeit unter `crux_core/src/core/embedded/`, logisch `crate::core::embedded`.
- **Geteilte Typen** aus `core/` (keine Duplikate mehr für `Effect`, `Request`, `RequestHandle`, `Resolvable`, `ResolveError`):
  - `core/effect.rs` — `Effect` shared; `EffectFFI` nur mit `std`
  - `core/request.rs`, `core/resolve.rs` — `no_std`-tauglich (`core::fmt`, `alloc::boxed::Box` nur wo nötig)
  - `core/mod.rs` — std-`Core` (`RwLock`/`Mutex`) hinter `#[cfg(feature = "std")]`
- **Nur embedded-spezifisch** in `core/embedded/`:
  - `command.rs` — `heapless::Deque` / `heapless::Vec`
  - `core.rs` — synchroner `Core` mit `RefCell`
  - `render.rs` — `render()`-Capability für Embedded

Abhängigkeit: optional **`heapless`** (Feature `embedded` in `crux_core/Cargo.toml`).

### 2. Runtime: `heapless` statt `alloc::Vec` / `VecDeque`

```text
QUEUE_CAPACITY = 8  (crux_core/src/core/embedded/command.rs)

Command:
  effects: Deque<Effect, 8>
  events:  Deque<Event, 8>

Core::process_event / process → Vec<Effect, 8>
```

- `push_*` / `merge` bei voller Queue → **Panic** mit klarer Meldung.
- Kein Wachstum, **keine Fragmentierung** durch Event-/Effect-Queues.

### 3. Platform: `PanicAlloc` (kein `linked_list_allocator`)

Datei: `examples/counter/shared/src/platform.rs`

- Früher: Heap über `linked_list_allocator` + `init_heap()` — **entfernt**.
- Jetzt: `#[global_allocator]` mit `PanicAlloc` — jeder `alloc`/`dealloc` → `panic!("unexpected alloc on embedded counter")`.
- `panic-halt` als Panic-Handler (CPU hält an).

### 4. App (`shared`): schlanke Typen für Embedded

Datei: `examples/counter/shared/src/app.rs`

| Typ | Desktop (`std`) | Embedded |
|-----|-----------------|----------|
| `ViewModel.count` | `String` (`format!(…)`) | `isize` (direkt aus `Model`) |
| `Event` | `enum` + Serde/Facet | kleines `enum`, kein Puffer im Event |
| `Effect` | `Render` | `Render` mit `resolves_never` |

**Wichtiger Bugfix aus der Bring-up-Phase:** `view()` mit `format!` → `String` → Alloc → Hang/OOM im `no_std`-Setup. Embedded-Build vermeidet das komplett.

### 5. Firmware (NUCLEO-F303RE)

Datei: `examples/counter/nucleo-f303re/src/main.rs`

- `#![no_std]` / `#![no_main]`
- Shell-Loop: Button (Flanke) / UART (`i`/`d`/`r`) → `Event` → `core.process_event` → LED + serielle Ausgabe aus `core.view().count` (`isize`)
- USART2, 115200, non-blocking read (`nb::Error::WouldBlock`)
- Kein `init_heap()`, kein dynamischer View-String

Build/Deploy: `just deploy` (Docker, Repo-Root gemountet). Lokal isoliert bauen:

```bash
cargo build --release --target thumbv7em-none-eabihf \
  --manifest-path examples/counter/nucleo-f303re/Cargo.toml
```

**Hinweis:** Ein bloßes `cargo build` *im* Firmware-Verzeichnis ohne `--manifest-path` kann fälschlich den **Haupt-Workspace** auflösen und `crux_core` mit `std` **und** `embedded` gleichzeitig kompilieren wollen → `compile_error!`. Der Docker-`just build` wechselt mit `-w` ins Firmware-Verzeichnis (eigenes `[workspace]` in `nucleo-f303re/Cargo.toml`).

### 6. Ablauf (vereinfacht)

```mermaid
flowchart LR
  subgraph shell [Shell main.rs]
    B1[B1 / UART]
    LED[LED PA5]
    UART[USART2 Log]
  end
  subgraph crux [crux_core embedded]
    PE[process_event]
    CMD[Command heapless 8]
    UPD[App::update]
    VIEW[App::view isize]
  end
  B1 -->|Event enum| PE
  PE --> UPD
  UPD --> CMD
  CMD -->|Effect Render never| shell
  PE --> VIEW
  VIEW --> LED
  VIEW --> UART
```

---

## Vergleich: Standard-Crux vs. Embedded (Counter)

| | `std` (Desktop/Mobile) | `embedded` (NUCLEO) |
|--|------------------------|---------------------|
| Core-Sync | `RwLock`, `Mutex` | `RefCell` |
| Command | async Executor, `Vec`/`VecDeque` | synchron, `heapless` |
| Bridge / FFI | ja | nein |
| View | `String` | `isize` |
| Heap | System-Allocator | **keiner** (`PanicAlloc`) |
| Typische Effects | viele Capabilities | nur `Render` (`resolves_never`) |

---

## Risiken (aktueller Stand)

### 1. Die Box-Falle (`resolves_once` / `resolves_many_times`)

In `core/resolve.rs` sind Callbacks weiterhin als **`alloc::boxed::Box<dyn FnOnce(…)>`** modelliert (geteilt mit `std`).

Im Counter wird nur **`Request::resolves_never`** genutzt (`render`) — **kein** aktiver Alloc über Callbacks.

**Risiko:** Sobald eine Capability asynchron mit Rückkanal genutzt wird (`resolves_once`, HTTP, Timer mit Callback, …), kann der Core **`alloc`** anfordern → **`PanicAlloc`** → Halt.

### 2. `QUEUE_CAPACITY = 8`

**Risiko:** Mehr als 8 Effects oder 8 zwischengespeicherte Follow-up-Events in **einer** Verarbeitungswelle (eine `update`-Kaskade, bevor der Event-Loop leer ist) → **Panic** (`crux embedded … queue overflow`).

Aktueller Counter: typisch 1× `Render` pro Event — weit unter 8. Komplexere State Machines können das sprengen.

### 3. `PanicAlloc` deckt nicht alles ab

- **Stack-Overflow**, Endlosschleifen, Hardware-Fehler: nicht abgedeckt.
- **`writeln!` / Formatting** in der Firmware: für `{count}` mit `isize` meist stack-only; generisches Formatting oder große Stacks in Dependencies können trotzdem problematisch sein.
- **Externe `no_std`-Crates** (JSON, MQTT, …): können intern `alloc` erwarten — würde bei uns sofort paniken.

### 4. Panic-Verhalten im Feld

Aktuell: **`panic-halt`** — MCU steht, kein automatischer Neustart, kein Fehlercode in NVM.

Für Dauerbetrieb ohne Reboot: unzureichend (siehe Checkliste).

### 5. Editor / rust-analyzer

`std` und `embedded` sind **mutually exclusive**. rust-analyzer aktiviert oft **beide** Features → scheinbare Fehler („`Core` defined multiple times“). **Echte Builds** mit genau einem Feature sind grün.

---

## Checkliste: Crux Embedded for Production

Übernommen und ergänzt aus Team-Rückmeldung; Priorität nach geplantem Produkt-Reifegrad.

### 1. Wann löst `PanicAlloc` aus? (Box-Falle)

| Auslöser | Im Counter? | Maßnahme |
|----------|-------------|----------|
| `String`, `Vec`, `format!` in App/`view` | vermieden (`isize`) | Code-Review, `#[deny]`/Clippy, Tests unter `embedded` |
| `resolves_once` / `resolves_many_times` | nein (nur `resolves_never`) | Framework-Patch oder kontrollierter Heap (s. Horizont) |
| Dependencies mit verstecktem `alloc` | nicht geprüft für viele Crates | Audit, `cargo tree`, Alloc-Tests |

**Ohne Heap:** Crux so erweitern, dass Callbacks z. B. über `fn`-Zeiger, ID + statische Dispatch-Tabelle oder **Callback-Pool / Arena** laufen — kein `Box<dyn …>`.

**Mit Heap:** Kleiner **TLSF** (oder vergleichbar), feste Obergrenze, striktes OOM-Verhalten + Watchdog.

### 2. Sizing `QUEUE_CAPACITY`

- [ ] Worst-Case-Analyse der State Machine: maximale gleichzeitige Effects + Events pro `process_event`-Welle.
- [ ] Kapazität setzen: **Worst Case + Margin** (nicht pauschal „8“ übernehmen).
- [ ] Bei Überschreitung: bewusst **Panic** (heute) vs. Drop-Policy / Fehler-Effect (Produktentscheidung).

### 3. Watchdog & Panic-Handling

- [ ] `panic-halt` → **`panic-reset`** oder NVIC-Reset.
- [ ] Hardware-Watchdog füttern im Hauptloop; bei Panic nicht füttern → Reset.
- [ ] Optional: Crash-Counter / Fehlercode in **RTC-Backup-Register** oder Flash-Sektor für Post-Mortem.

### 4. Schlanke App-Daten & externe Crates

- [ ] Events/Effects: keine großen Arrays im `enum`; Referenzen auf **statische** oder **heapless** Puffer.
- [ ] Nur Crates, die unter `no_std` **ohne** `alloc` auskommen (oder bewusst mit TLSF-Heap).
- [ ] Serde: eher `serde` + feste Typen; `serde_json` mit Alloc nur mit Heap-Strategie.

### 5. Build & CI

- [ ] Firmware immer mit **`--manifest-path examples/counter/nucleo-f303re/Cargo.toml`** (oder `just build`).
- [ ] CI: `cargo build -p crux_core --no-default-features --features embedded`, `cargo test -p crux_core_embedded_smoke`.
- [ ] Optional: Linker-Script, Stack-Größe, `nm`/`size` auf Binary.

### 6. Tests vor Release

- [ ] Embedded-Smoke (`crux_core/embedded_smoke`).
- [ ] Hardware: B1, UART `i`/`d`/`r`, LED gerade/ungerade, Dauerlauf (Stunden).
- [ ] Negativtest: absichtlich `alloc` in Test-Build → erwarteter Panic (Regression für `PanicAlloc`).

---

## Was wir bewusst noch nicht getan haben

| Thema | Status |
|-------|--------|
| TLSF / `embedded-alloc` | nicht eingebunden |
| OOM-Recovery / graceful degradation | nicht implementiert |
| `resolves_once` ohne `Box` | Framework unverändert (nur im Counter nicht genutzt) |
| Dynamische `QUEUE_CAPACITY` | fest 8 |
| TockOS / Embassy-Integration | nicht begonnen |
| Netzwerk-Capabilities (HTTP, MQTT) auf MCU | nicht begonnen |
| Dokumentation in mdBook (`docs/`) | dieses File unter `examples/counter/` |

---

## Am Horizont: zwei strategische Richtungen

Wenn ihr von **Counter-Demo** zu **echten Produkten** (Sensoren, Netzwerk, lange Laufzeit, RTOS) geht, ist die Leitfrage:

> **Crux weiter heapless machen** (Callbacks, Queues, Payloads ohne `Box`/`Vec`)  
> **oder** einen **kleinen, deterministischen Heap** mit TLSF + klarem OOM- und Reset-Konzept **bewusst** einführen?

### Richtung A: Heapless-Crux (Framework-Erweiterung)

- Callbacks als `fn`-Pointer + Kontext, oder typisierte Callback-IDs in einem festen Pool.
- Effect-Payloads nur `Copy` / `heapless` / `&'static` / Slices in statische Buffer.
- Passt zu: kleine MCUs, safety-critical, sehr vorhersagbare Latenz.
- Aufwand: **mittel bis hoch** in `crux_core` / Macros / Capabilities.

### Richtung B: Kontrollierter Heap (Produkt-Realität IoT)

- TLSF (oder ähnlich), feste Heap-Größe im Linker-Script.
- Panic bei OOM **oder** Fehler-Effect an die Shell; Watchdog-Reset.
- Netzwerk-Stacks, JSON, dynamische Antwortgrößen werden machbar.
- Aufwand: **Infrastruktur** (Allocator, Monitoring, Tests), weniger Framework-Umbau.

### RTOS / async (Embassy, TockOS)

- Crux-`Core` bleibt synchron aufrufbar; Integration typischerweise:
  - Embassy-Task ruft `process_event` / wendet Effects an,
  - asynchrone Treiber lösen später `resolve` auf (dann **Box- oder Heap-Frage** relevant).
- Tock: ähnlich, mit stärkerer Isolation — Alloc-Strategie an Tock-Allocator koppeln.

**Pragmatische Empfehlung für viele IoT-Produkte:** Counter-Pfad (A) für UI/State-Machine beibehalten; für **Netzwerk** eher (B) mit kleinem TLSF und harten Limits — oder Netzwerk komplett **außerhalb** von Crux in einer dedizierten Task mit festen Buffern.

---

## Referenzen im Repo

| Thema | Pfad |
|-------|------|
| Embedded Command / Queue | `crux_core/src/core/embedded/command.rs` |
| Embedded Core | `crux_core/src/core/embedded/core.rs` |
| Shared Request/Resolve | `crux_core/src/core/request.rs`, `resolve.rs` |
| PanicAlloc | `examples/counter/shared/src/platform.rs` |
| App (embedded ViewModel) | `examples/counter/shared/src/app.rs` |
| Firmware | `examples/counter/nucleo-f303re/src/main.rs` |
| Build/Serial | `examples/counter/nucleo-f303re/justfile`, `README.md` |
| Embedded smoke test | `crux_core/embedded_smoke/tests/smoke.rs` |

---

## Fazit

Für die **aktuelle Ausbaustufe** (NUCLEO, Counter, deterministischer Demo-Pfad) ist das Design **konsistent und robust**: `heapless`-Queues, synchroner Core, `resolves_never`, schlanke View-Daten und `PanicAlloc` als Sicherheitsnetz.

Für **Production** mit Netzwerk, asynchronen Capabilities und Monats-/Jahres-Laufzeit müsst ihr bewusst entscheiden zwischen **Framework heapless** und **kontrolliertem Heap** — und mindestens **Queue-Sizing**, **Panic-Reset/Watchdog** und **Dependency-Audit** abarbeiten.

Dieses Dokument soll bei Architektur-Reviews und der nächsten Ausbaustufe als gemeinsame Referenz dienen.
