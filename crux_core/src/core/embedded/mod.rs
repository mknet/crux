//! Embedded (`no_std` + `alloc`) runtime for Crux apps.
//!
//! Enabled with the `embedded` feature (disable default `std`). This variant of
//! `core` reuses the shared [`Effect`](crate::Effect), [`Request`](crate::Request),
//! [`Resolvable`](crate::Resolvable), and [`ResolveError`](crate::ResolveError)
//! types from the parent module and only provides the `no_std` [`Command`] and
//! [`Core`] (synchronous, `heapless`-backed) plus the matching [`render`].

pub mod command;
pub mod core;
pub mod render;

pub use command::Command;
pub use core::Core;
