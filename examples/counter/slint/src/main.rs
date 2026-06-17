//! Crux counter shell using [Slint](https://slint.dev/).

use shared::{Core, Counter, Effect, Event};
use slint::SharedString;
use std::cell::RefCell;
use std::rc::Rc;

slint::include_modules!();

fn sync_label(ui: &MainWindow, core: &Rc<RefCell<Core<Counter>>>) {
    let text: SharedString = core.borrow().view().count.as_str().into();
    ui.set_count_label(text);
}

fn dispatch(core: &Rc<RefCell<Core<Counter>>>, event: Event) {
    for effect in core.borrow_mut().process_event(event) {
        match effect {
            Effect::Render(_) => {}
        }
    }
}

fn main() -> Result<(), slint::PlatformError> {
    let ui = MainWindow::new()?;
    let core = Rc::new(RefCell::new(Core::new()));
    sync_label(&ui, &core);

    let ui_weak = ui.as_weak();
    let core_inc = Rc::clone(&core);
    ui.on_increment(move || {
        dispatch(&core_inc, Event::Increment);
        if let Some(ui) = ui_weak.upgrade() {
            sync_label(&ui, &core_inc);
        }
    });

    let ui_weak = ui.as_weak();
    let core_dec = Rc::clone(&core);
    ui.on_decrement(move || {
        dispatch(&core_dec, Event::Decrement);
        if let Some(ui) = ui_weak.upgrade() {
            sync_label(&ui, &core_dec);
        }
    });

    let ui_weak = ui.as_weak();
    let core_rst = Rc::clone(&core);
    ui.on_reset(move || {
        dispatch(&core_rst, Event::Reset);
        if let Some(ui) = ui_weak.upgrade() {
            sync_label(&ui, &core_rst);
        }
    });

    ui.run()
}
