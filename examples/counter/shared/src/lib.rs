#![allow(clippy::unsafe_derive_deserialize)]
#![cfg_attr(feature = "embedded", no_std)]

#[cfg(feature = "embedded")]
extern crate alloc;

mod app;
#[cfg(feature = "embedded")]
pub mod platform;
#[cfg(not(feature = "embedded"))]
pub mod ffi;

pub use app::*;
pub use crux_core::Core;
