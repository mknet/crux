use core::mem;

use thiserror::Error;

type ResolveOnce<Out> = alloc::boxed::Box<dyn FnOnce(Out) + Send>;
type ResolveMany<Out> = alloc::boxed::Box<dyn Fn(Out) -> Result<(), ()> + Send>;

/// Callback used to resolve an effect request.
pub enum RequestHandle<Out> {
    Never,
    Once(ResolveOnce<Out>),
    Many(ResolveMany<Out>),
}

pub trait Resolvable<Output> {
    /// Resolve the request with the given output.
    ///
    /// # Errors
    ///
    /// Returns an error if the request is not expected to be resolved.
    fn resolve(&mut self, output: Output) -> Result<(), ResolveError>;
}

impl<Output> Resolvable<Output> for RequestHandle<Output> {
    fn resolve(&mut self, output: Output) -> Result<(), ResolveError> {
        match self {
            RequestHandle::Never => Err(ResolveError::Never),
            RequestHandle::Many(f) => f(output).map_err(|()| ResolveError::FinishedMany),
            RequestHandle::Once(_) => {
                if let RequestHandle::Once(f) = mem::replace(self, RequestHandle::Never) {
                    f(output);
                }
                Ok(())
            }
        }
    }
}

#[derive(Error, Debug, PartialEq, Eq)]
pub enum ResolveError {
    #[error("Attempted to resolve a request that is not expected to be resolved.")]
    Never,
    #[error("Attempted to resolve a request that has concluded.")]
    FinishedMany,
}
