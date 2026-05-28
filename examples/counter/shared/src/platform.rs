//! Embedded platform setup. Panics on any unexpected heap allocation.

#![allow(unsafe_code)]

use core::alloc::{GlobalAlloc, Layout};

use panic_halt as _;

struct PanicAlloc;

unsafe impl GlobalAlloc for PanicAlloc {
    unsafe fn alloc(&self, _layout: Layout) -> *mut u8 {
        core::panic!("unexpected alloc on embedded counter");
    }

    unsafe fn dealloc(&self, _ptr: *mut u8, _layout: Layout) {
        core::panic!("unexpected dealloc on embedded counter");
    }
}

#[global_allocator]
static ALLOC: PanicAlloc = PanicAlloc;
