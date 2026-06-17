use flutter_rust_bridge::frb;
use shared::CoreFFI;
use std::sync::Mutex;

/// Opaque handle to the Crux core.
///
/// `flutter_rust_bridge` wraps this so the Dart side holds a reference-counted
/// pointer. All byte-array methods mirror the three operations of the
/// [`CoreFFI`] bridge: update, resolve, and view.
#[frb(opaque)]
pub struct CruxCore {
    inner: Mutex<CoreFFI>,
}

impl CruxCore {
    /// Create a new core instance.
    #[frb(sync)]
    pub fn new() -> CruxCore {
        CruxCore {
            inner: Mutex::new(CoreFFI::new()),
        }
    }

    /// Send a bincode-serialized [`Event`] and return the resulting effects
    /// (bincode-serialized `Vec<Request>`).
    pub fn update(&self, data: Vec<u8>) -> Vec<u8> {
        self.inner.lock().expect("core lock poisoned").update(&data)
    }

    /// Resolve an outstanding effect identified by `id` with `data`
    /// (bincode-serialized effect response) and return any further effects.
    pub fn resolve(&self, id: u32, data: Vec<u8>) -> Vec<u8> {
        self.inner
            .lock()
            .expect("core lock poisoned")
            .resolve(id, &data)
    }

    /// Get the current view model as bincode-serialized bytes.
    pub fn view(&self) -> Vec<u8> {
        self.inner.lock().expect("core lock poisoned").view()
    }
}
