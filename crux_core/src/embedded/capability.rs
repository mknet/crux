/// Operation links the input and output of a side-effect.
pub trait Operation: Send + 'static {
    /// Output type returned by the shell when the effect completes.
    type Output: Send + Unpin + 'static;
}
