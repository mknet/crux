//! Crux counter shell using [GPUI](https://gpui.rs/) (GPU UI, macOS / Linux).
//!
//! See `README.md` for platform requirements.

use gpui::{
    App, Application, Bounds, ClickEvent, Context, SharedString, TitlebarOptions, Window,
    WindowBounds, WindowOptions, div, prelude::*, px, rgb, size,
};
use shared::{Core, Counter, Effect, Event as AppEvent};

struct CounterView {
    core: Core<Counter>,
}

impl CounterView {
    fn dispatch(&mut self, event: AppEvent, cx: &mut Context<Self>) {
        for effect in self.core.process_event(event) {
            match effect {
                Effect::Render(_) => {}
            }
        }
        cx.notify();
    }
}

impl Render for CounterView {
    fn render(&mut self, _window: &mut Window, cx: &mut Context<Self>) -> impl IntoElement {
        let label: SharedString = self.core.view().count.clone().into();

        div()
            .flex()
            .flex_col()
            .gap_3()
            .p_6()
            .bg(rgb(0x2d2d2d))
            .min_h_full()
            .justify_center()
            .items_center()
            .text_color(rgb(0xf0f0f0))
            .child(div().text_xl().child(label))
            .child(
                div()
                    .flex()
                    .gap_2()
                    .justify_center()
                    .items_center()
                    .child(
                        div()
                            .id("counter-reset")
                            .px_4()
                            .py_2()
                            .rounded_md()
                            .bg(rgb(0x8b0000))
                            .cursor_pointer()
                            .child("Reset")
                            .on_click(cx.listener(|this, _: &ClickEvent, _, cx| {
                                this.dispatch(AppEvent::Reset, cx);
                            })),
                    )
                    .child(
                        div()
                            .id("counter-increment")
                            .px_4()
                            .py_2()
                            .rounded_md()
                            .bg(rgb(0x2e7d32))
                            .cursor_pointer()
                            .child("Increment")
                            .on_click(cx.listener(|this, _: &ClickEvent, _, cx| {
                                this.dispatch(AppEvent::Increment, cx);
                            })),
                    )
                    .child(
                        div()
                            .id("counter-decrement")
                            .px_4()
                            .py_2()
                            .rounded_md()
                            .bg(rgb(0xf9a825))
                            .cursor_pointer()
                            .child("Decrement")
                            .on_click(cx.listener(|this, _: &ClickEvent, _, cx| {
                                this.dispatch(AppEvent::Decrement, cx);
                            })),
                    ),
            )
    }
}

fn main() {
    Application::new().run(|cx: &mut App| {
        let bounds = Bounds::centered(None, size(px(420.), px(280.)), cx);
        cx.open_window(
            WindowOptions {
                titlebar: Some(TitlebarOptions {
                    title: Some("Crux Counter — GPUI".into()),
                    ..Default::default()
                }),
                window_bounds: Some(WindowBounds::Windowed(bounds)),
                ..Default::default()
            },
            |_, cx| cx.new(|_| CounterView { core: Core::new() }),
        )
        .expect("open window");
        cx.activate(true);
    });
}
