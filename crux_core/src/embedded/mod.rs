//! Embedded (`no_std` + `alloc`) runtime for Crux apps.
//!
//! Enabled with the `embedded` feature (disable default `std`). The public types
//! [`Core`](Core), [`Command`](command::Command), [`Request`](request::Request), and
//! [`render`](render::render) match the standard API so application code can stay the same.

pub mod capability;
pub mod command;
pub mod core;
pub mod effect;
pub mod render;
pub mod request;
pub mod resolve;

pub use command::Command;
pub use core::Core;
pub use effect::Effect;
pub use request::Request;
pub use resolve::{RequestHandle, Resolvable, ResolveError};
