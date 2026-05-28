//! Crux Counter auf NUCLEO-F303RE (Build/Deploy wie mk/embedded/stm32).

#![no_std]
#![no_main]

use cortex_m_rt::entry;
use crux_core::Core;
use embedded_hal::digital::v2::{InputPin, OutputPin};
use shared::{Counter, Event};
use stm32f3xx_hal::{pac, prelude::*};

#[entry]
fn main() -> ! {
    let dp = pac::Peripherals::take().unwrap();
    let cp = cortex_m::Peripherals::take().unwrap();

    let mut flash = dp.FLASH.constrain();
    let mut rcc = dp.RCC.constrain();
    let clocks = rcc.cfgr.freeze(&mut flash.acr);

    let mut gpioa = dp.GPIOA.split(&mut rcc.ahb);
    let mut gpioc = dp.GPIOC.split(&mut rcc.ahb);

    let mut ld2 = gpioa
        .pa5
        .into_push_pull_output(&mut gpioa.moder, &mut gpioa.otyper);

    let button = gpioc
        .pc13
        .into_pull_up_input(&mut gpioc.moder, &mut gpioc.pupdr);

    let mut delay = stm32f3xx_hal::delay::Delay::new(cp.SYST, clocks);

    let core = Core::<Counter>::new();

    let _ = core.process_event(Event::Reset);
    update_led(&mut ld2, core.view().count);

    let mut last_low = button.is_low().unwrap_or(false);
    loop {
        let now_low = button.is_low().unwrap_or(false);
        let pressed_edge = now_low && !last_low;

        if pressed_edge {
            let _effects = core.process_event(Event::Increment);
            update_led(&mut ld2, core.view().count);
            delay.delay_ms(200u16);
            while button.is_low().unwrap_or(true) {}
            delay.delay_ms(50u16);
        }

        last_low = now_low;
        delay.delay_ms(20u16);
    }
}

/// Even count → LED on, odd count → LED off.
fn update_led<L>(ld2: &mut L, count: isize)
where
    L: OutputPin,
{
    if count % 2 == 0 {
        ld2.set_high().ok();
    } else {
        ld2.set_low().ok();
    }
}
