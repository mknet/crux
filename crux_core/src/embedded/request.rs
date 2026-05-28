use core::fmt::{self, Debug};

use super::capability::Operation;
use super::resolve::{RequestHandle, Resolvable, ResolveError};

/// Effect request from the core to the shell.
pub struct Request<Op>
where
    Op: Operation,
{
    pub operation: Op,
    pub handle: RequestHandle<Op::Output>,
}

impl<Op> Request<Op>
where
    Op: Operation,
{
    /// Resolve the request with the given output.
    ///
    /// # Errors
    ///
    /// Returns an error if the request does not expect to be resolved.
    pub fn resolve(&mut self, output: Op::Output) -> Result<(), ResolveError> {
        self.handle.resolve(output)
    }

    pub fn split(self) -> (Op, RequestHandle<Op::Output>) {
        (self.operation, self.handle)
    }

    pub(crate) fn resolves_never(operation: Op) -> Self {
        Self {
            operation,
            handle: RequestHandle::Never,
        }
    }

    pub(crate) fn resolves_once<F>(operation: Op, resolve: F) -> Self
    where
        F: FnOnce(Op::Output) + Send + 'static,
    {
        Self {
            operation,
            handle: RequestHandle::Once(alloc::boxed::Box::new(resolve)),
        }
    }
}

impl<Op> Resolvable<Op::Output> for Request<Op>
where
    Op: Operation,
{
    fn resolve(&mut self, output: Op::Output) -> Result<(), ResolveError> {
        self.handle.resolve(output)
    }
}

impl<Op> Debug for Request<Op>
where
    Op: Operation + Debug,
{
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.debug_tuple("Request").field(&self.operation).finish()
    }
}
