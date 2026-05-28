use core::cell::RefCell;

use heapless::Vec;

use super::command::{Command, QUEUE_CAPACITY};
use super::resolve::{Resolvable, ResolveError};
use crate::App;

/// Crux core for embedded shells (`embedded` feature).
///
/// Same role as [`crate::core::Core`]: `process_event`, `resolve`, and `view`.
pub struct Core<A>
where
    A: App,
{
    model: RefCell<A::Model>,
    app: A,
    root_command: RefCell<Command<A::Effect, A::Event>>,
}

impl<A> Core<A>
where
    A: App + Default,
    A::Model: Default,
{
    #[must_use]
    pub fn new() -> Self {
        Self {
            model: RefCell::new(A::Model::default()),
            app: A::default(),
            root_command: RefCell::new(Command::done()),
        }
    }
}

impl<A> Core<A>
where
    A: App,
{
    #[must_use]
    pub fn new_with(app: A, model: A::Model) -> Self {
        Self {
            model: RefCell::new(model),
            app,
            root_command: RefCell::new(Command::done()),
        }
    }

    /// Run `update` for `event` and return effect requests for the shell.
    pub fn process_event(&self, event: A::Event) -> Vec<A::Effect, QUEUE_CAPACITY> {
        let command = {
            let mut model = self.model.borrow_mut();
            self.app.update(event, &mut model)
        };

        {
            let mut root_command = self.root_command.borrow_mut();
            root_command.merge(command);
        }

        self.process()
    }

    /// Resolve an effect and return any follow-up effects.
    ///
    /// # Errors
    ///
    /// Errors if the request cannot (or should not) be resolved.
    pub fn resolve<Output>(
        &self,
        request: &mut impl Resolvable<Output>,
        result: Output,
    ) -> Result<Vec<A::Effect, QUEUE_CAPACITY>, ResolveError> {
        request.resolve(result)?;
        Ok(self.process())
    }

    fn process(&self) -> Vec<A::Effect, QUEUE_CAPACITY> {
        loop {
            let event = {
                let mut root_command = self.root_command.borrow_mut();
                root_command.pop_event()
            };

            let Some(event) = event else {
                break;
            };

            let command = {
                let mut model = self.model.borrow_mut();
                self.app.update(event, &mut model)
            };

            {
                let mut root_command = self.root_command.borrow_mut();
                root_command.merge(command);
            }
        }

        let mut root_command = self.root_command.borrow_mut();
        root_command.take_effects()
    }

    /// Current view model for the shell UI.
    pub fn view(&self) -> A::ViewModel {
        let model = self.model.borrow();
        self.app.view(&model)
    }
}

impl<A> Default for Core<A>
where
    A: App + Default,
    A::Model: Default,
{
    fn default() -> Self {
        Self::new()
    }
}
