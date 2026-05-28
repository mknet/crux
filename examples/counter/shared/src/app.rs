// ANCHOR: app
use crux_core::{
    App, Command,
    macros::effect,
    render::{RenderOperation, render},
};
#[cfg(not(feature = "embedded"))]
use facet::Facet;
use serde::{Deserialize, Serialize};

#[cfg_attr(not(feature = "embedded"), derive(Facet))]
#[derive(Serialize, Deserialize, Clone, Debug)]
#[cfg_attr(not(feature = "embedded"), repr(C))]
pub enum Event {
    Increment,
    Decrement,
    Reset,
}

#[cfg_attr(not(feature = "embedded"), effect(facet_typegen))]
#[cfg_attr(feature = "embedded", effect)]
#[derive(Debug)]
pub enum Effect {
    Render(RenderOperation),
}

#[derive(Default)]
pub struct Model {
    count: isize,
}

#[cfg_attr(not(feature = "embedded"), derive(Facet))]
#[derive(Serialize, Deserialize, Clone, Default)]
#[cfg_attr(feature = "embedded", derive(Copy, PartialEq, Eq))]
pub struct ViewModel {
    #[cfg(not(feature = "embedded"))]
    pub count: String,
    #[cfg(feature = "embedded")]
    pub count: isize,
}

#[derive(Default)]
pub struct Counter;

// ANCHOR: impl_app
impl App for Counter {
    type Event = Event;
    type Model = Model;
    type ViewModel = ViewModel;
    type Effect = Effect;

    fn update(&self, event: Event, model: &mut Model) -> Command<Effect, Event> {
        match event {
            Event::Increment => model.count += 1,
            Event::Decrement => model.count -= 1,
            Event::Reset => model.count = 0,
        }

        render()
    }

    fn view(&self, model: &Model) -> ViewModel {
        #[cfg(feature = "embedded")]
        {
            ViewModel {
                count: model.count,
            }
        }
        #[cfg(not(feature = "embedded"))]
        {
            ViewModel {
                count: format!("Count is: {}", model.count),
            }
        }
    }
}
// ANCHOR_END: impl_app
// ANCHOR_END: app

// ANCHOR: test
#[cfg(test)]
mod test {
    use super::*;

    #[test]
    fn renders() {
        let app = Counter;
        let mut model = Model::default();

        app.update(Event::Reset, &mut model).expect_only_render();
    }

    #[test]
    fn shows_initial_count() {
        let app = Counter;
        let model = Model::default();

        let actual_view = app.view(&model).count;
        let expected_view = "Count is: 0";
        assert_eq!(actual_view, expected_view);
    }

    #[test]
    fn increments_count() {
        let app = Counter;
        let mut model = Model::default();

        app.update(Event::Increment, &mut model)
            .expect_only_render();

        let actual_view = app.view(&model).count;
        let expected_view = "Count is: 1";
        assert_eq!(actual_view, expected_view);
    }

    #[test]
    fn decrements_count() {
        let app = Counter;
        let mut model = Model::default();

        app.update(Event::Decrement, &mut model)
            .expect_only_render();

        let actual_view = app.view(&model).count;
        let expected_view = "Count is: -1";
        assert_eq!(actual_view, expected_view);
    }

    #[test]
    fn resets_count() {
        let app = Counter;
        let mut model = Model::default();

        let _ = app.update(Event::Increment, &mut model);
        let _ = app.update(Event::Reset, &mut model);

        // Was the view updated correctly?
        let actual = app.view(&model).count;
        let expected = "Count is: 0";
        assert_eq!(actual, expected);
    }

    #[test]
    fn counts_up_and_down() {
        let app = Counter;
        let mut model = Model::default();

        let _ = app.update(Event::Increment, &mut model);
        let _ = app.update(Event::Reset, &mut model);
        let _ = app.update(Event::Decrement, &mut model);
        let _ = app.update(Event::Increment, &mut model);
        let _ = app.update(Event::Increment, &mut model);

        // Was the view updated correctly?
        let actual = app.view(&model).count;
        let expected = "Count is: 1";
        assert_eq!(actual, expected);
    }
}
// ANCHOR_END: test
