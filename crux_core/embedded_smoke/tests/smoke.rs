use crux_core::{
    App, Command, Core,
    render::{RenderOperation, render},
};

#[derive(Default)]
struct Model {
    value: u8,
}

#[derive(Clone, Debug, PartialEq, Eq)]
enum Event {
    Inc,
}

#[derive(Debug)]
enum Effect {
    Render(crux_core::Request<RenderOperation>),
}

impl From<crux_core::Request<RenderOperation>> for Effect {
    fn from(value: crux_core::Request<RenderOperation>) -> Self {
        Self::Render(value)
    }
}

impl crux_core::Effect for Effect {}

#[derive(Default)]
struct TestApp;

impl App for TestApp {
    type Event = Event;
    type Model = Model;
    type ViewModel = u8;
    type Effect = Effect;

    fn update(&self, event: Event, model: &mut Model) -> Command<Effect, Event> {
        if matches!(event, Event::Inc) {
            model.value += 1;
        }
        render()
    }

    fn view(&self, model: &Model) -> u8 {
        model.value
    }
}

#[test]
fn process_event_returns_render() {
    let core = Core::<TestApp>::new();
    let mut effects = core.process_event(Event::Inc);
    assert_eq!(effects.len(), 1);
    assert!(matches!(effects.pop().unwrap(), Effect::Render(_)));
    assert_eq!(core.view(), 1);
}
