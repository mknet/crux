use serde::{Deserialize, Serialize};

use super::capability::Operation;
use super::command::Command;
use super::request::Request;

/// Notify the shell that the UI should be redrawn.
#[allow(clippy::unsafe_derive_deserialize)]
#[derive(Clone, Serialize, Deserialize, Debug, PartialEq, Eq)]
pub struct RenderOperation;

impl Operation for RenderOperation {
    type Output = ();
}

/// Signal to the shell that the UI should be redrawn.
#[must_use]
pub fn render<Effect, Event>() -> Command<Effect, Event>
where
    Effect: From<Request<RenderOperation>> + Send + 'static,
    Event: Send + 'static,
{
    let mut command = Command::done();
    command.push_effect(Request::resolves_never(RenderOperation).into());
    command
}
