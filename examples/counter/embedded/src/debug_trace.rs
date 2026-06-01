//! Boot-stage markers on USART2 (captured by `just serial-debug` on the host).
#![allow(dead_code)]

use core::fmt::Write;

pub fn marker<S: Write>(serial: &mut S, hypothesis_id: &str, stage: &str) {
    let _ = writeln!(serial, "DBG:{hypothesis_id}:{stage}");
}

pub fn marker_data<S: Write, T: core::fmt::Display>(serial: &mut S, hypothesis_id: &str, msg: &str, v: T) {
    let _ = writeln!(serial, "DBG:{hypothesis_id}:{msg}:{v}");
}
