use heapless::{Deque, Vec};

use crate::Request;
use crate::capability::Operation;

/// Maximum queued effects or follow-up events per command.
pub const QUEUE_CAPACITY: usize = 8;

/// Synchronous command for embedded targets (`embedded` feature).
///
/// API surface matches the std [`Command`](crate::command::Command) for typical app code:
/// `done`, `event`, `and`, `all`, `effects`, and `events`.
#[must_use = "Unused commands never execute. Return the command from your app's update function or combine it with other commands with Command::and or Command::all"]
pub struct Command<Effect, Event> {
    effects: Deque<Effect, QUEUE_CAPACITY>,
    events: Deque<Event, QUEUE_CAPACITY>,
}

impl<Effect, Event> Command<Effect, Event> {
    /// Empty, completed command.
    pub fn done() -> Self {
        Self {
            effects: Deque::new(),
            events: Deque::new(),
        }
    }

    /// Command that dispatches a single event (processed when the core runs).
    pub fn event(event: Event) -> Self {
        let mut command = Self::done();
        command.push_event(event);
        command
    }

    /// Append another command's effects and events (concurrent composition).
    pub fn and(mut self, other: Self) -> Self {
        self.merge(other);
        self
    }

    /// Run commands concurrently (effect/event order: left-to-right per command).
    pub fn all<I>(commands: I) -> Self
    where
        I: IntoIterator<Item = Self>,
    {
        let mut command = Self::done();
        for other in commands {
            command.merge(other);
        }
        command
    }

    /// Drain effects after the command has settled.
    pub fn effects(&mut self) -> impl Iterator<Item = Effect> + '_ {
        EffectsDrain { command: self }
    }

    /// Drain follow-up events after the command has settled.
    pub fn events(&mut self) -> impl Iterator<Item = Event> + '_ {
        EventsDrain { command: self }
    }

    pub(crate) fn push_effect(&mut self, effect: Effect) {
        self.effects
            .push_back(effect)
            .unwrap_or_else(|_| panic!("crux embedded effect queue overflow"));
    }

    pub(crate) fn push_event(&mut self, event: Event) {
        self.events
            .push_back(event)
            .unwrap_or_else(|_| panic!("crux embedded event queue overflow"));
    }

    pub(crate) fn merge(&mut self, mut other: Self) {
        while let Some(effect) = other.effects.pop_front() {
            self.push_effect(effect);
        }
        while let Some(event) = other.events.pop_front() {
            self.push_event(event);
        }
    }

    pub(crate) fn take_effects(&mut self) -> Vec<Effect, QUEUE_CAPACITY> {
        let mut out = Vec::new();
        while let Some(effect) = self.effects.pop_front() {
            out.push(effect)
                .unwrap_or_else(|_| panic!("crux embedded effect buffer overflow"));
        }
        out
    }

    pub(crate) fn pop_event(&mut self) -> Option<Event> {
        self.events.pop_front()
    }

    #[allow(dead_code)]
    pub(crate) fn has_pending(&self) -> bool {
        !self.effects.is_empty() || !self.events.is_empty()
    }
}

struct EffectsDrain<'a, Effect, Event> {
    command: &'a mut Command<Effect, Event>,
}

impl<Effect, Event> Iterator for EffectsDrain<'_, Effect, Event> {
    type Item = Effect;

    fn next(&mut self) -> Option<Self::Item> {
        self.command.effects.pop_front()
    }
}

struct EventsDrain<'a, Effect, Event> {
    command: &'a mut Command<Effect, Event>,
}

impl<Effect, Event> Iterator for EventsDrain<'_, Effect, Event> {
    type Item = Event;

    fn next(&mut self) -> Option<Self::Item> {
        self.command.events.pop_front()
    }
}

impl<Effect, Event> Default for Command<Effect, Event> {
    fn default() -> Self {
        Self::done()
    }
}

impl<Effect, Event> FromIterator<Command<Effect, Event>> for Command<Effect, Event> {
    fn from_iter<I: IntoIterator<Item = Command<Effect, Event>>>(iter: I) -> Self {
        Self::all(iter)
    }
}

/// Start a one-off notification to the shell (used by custom capabilities).
#[allow(dead_code)]
pub fn notify_shell<Effect, Event, Op>(operation: Op) -> Command<Effect, Event>
where
    Op: Operation,
    Effect: From<Request<Op>> + Send + 'static,
    Event: Send + 'static,
{
    let mut command = Command::done();
    command.push_effect(Request::resolves_never(operation).into());
    command
}
