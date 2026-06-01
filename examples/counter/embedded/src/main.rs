//! Crux Counter auf NUCLEO-F303RE (Build/Deploy wie mk/embedded/stm32).
//!
//! - **B1** (blau, PC13): `Event::Increment`
//! - **LD2** (grün, PA5): an bei geradem Zähler
//! - **USB-VCP** (USART2 PA2/PA3, 115200): Log + `i`/`d`/`r`
//! - **B2** (schwarz): Hardware-**Reset**, kein App-Event

#![no_std]
#![no_main]

use core::fmt::Write;

use cortex_m_rt::entry;
use crux_core::Core;
use embedded_hal::digital::v2::{InputPin, OutputPin};
use embedded_hal::serial::Read;
use nb::Error as NbError;
use shared::{Counter, Event};
use stm32f3xx_hal::{
    gpio::{self, AF7, PushPull},
    pac,
    prelude::*,
    serial::{config::Config, Serial},
};

type Usart2 = Serial<pac::USART2, (gpio::PA2<AF7<PushPull>>, gpio::PA3<AF7<PushPull>>)>;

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

    let tx = gpioa
        .pa2
        .into_af_push_pull::<7>(&mut gpioa.moder, &mut gpioa.otyper, &mut gpioa.afrl);
    let mut rx = gpioa
        .pa3
        .into_af_push_pull::<7>(&mut gpioa.moder, &mut gpioa.otyper, &mut gpioa.afrl);
    rx.internal_pull_up(&mut gpioa.pupdr, true);

    let mut serial = Serial::new(
        dp.USART2,
        (tx, rx),
        Config::default().baudrate(115_200.Bd()),
        clocks,
        &mut rcc.apb1,
    );

    let mut delay = stm32f3xx_hal::delay::Delay::new(cp.SYST, clocks);

    print_banner(&mut serial);

    let core = Core::<Counter>::new();

    let _ = core.process_event(Event::Reset);
    apply_view(&mut ld2, &mut serial, core.view().count);

    let mut last_low = button.is_low().unwrap_or(false);
    loop {
        if let Some(event) = poll_serial(&mut serial) {
            let _ = core.process_event(event);
            apply_view(&mut ld2, &mut serial, core.view().count);
        }

        let now_low = button.is_low().unwrap_or(false);
        let pressed_edge = now_low && !last_low;

        if pressed_edge {
            let _ = core.process_event(Event::Increment);
            apply_view(&mut ld2, &mut serial, core.view().count);
            delay.delay_ms(200u16);
            while button.is_low().unwrap_or(true) {}
            delay.delay_ms(50u16);
        }

        last_low = now_low;
        delay.delay_ms(20u16);
    }
}

fn print_banner(serial: &mut Usart2) {
    let _ = serial.write_str("=== Crux counter (NUCLEO-F303RE) ===\r\n");
    let _ = serial.write_str("B1=blue button: increment\r\n");
    let _ = serial.write_str("Serial: i=increment d=decrement r=reset\r\n");
    let _ = serial.write_str("B2=black button: MCU reset (not decrement)\r\n");
}

fn print_count(serial: &mut Usart2, count: isize) {
    let _ = writeln!(serial, "Count is: {count}");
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

fn apply_view<L>(ld2: &mut L, serial: &mut Usart2, count: isize)
where
    L: OutputPin,
{
    update_led(ld2, count);
    print_count(serial, count);
}

fn poll_serial(serial: &mut Usart2) -> Option<Event> {
    match serial.read() {
        Ok(byte) => match byte {
            b'i' | b'I' => Some(Event::Increment),
            b'd' | b'D' => Some(Event::Decrement),
            b'r' | b'R' => Some(Event::Reset),
            _ => None,
        },
        Err(NbError::WouldBlock) => None,
        Err(_) => None,
    }
}
