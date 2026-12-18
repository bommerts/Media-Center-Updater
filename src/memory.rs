//! Use the Windows process heap for the whole app, including responses passed
//! across the test interface. A document owns its arena and frees it in one pass.
use crate::*;
use windows_sys::Win32::System::Memory::{GetProcessHeap, HeapAlloc, HeapFree, HeapReAlloc, HEAP_ZERO_MEMORY};

#[cold]
unsafe fn oom() -> ! {
    FatalAppExitW(0, w!("Media Center Updater ran out of memory and has to close."));
    ExitProcess(3)
}

// No allocation request for application data has alignment over 16 on x64.
#[inline]
unsafe fn allocate<T>(bytes: usize, flags: u32) -> *mut T {
    debug_assert!(core::mem::align_of::<T>() <= 16);
    heap_alloc(bytes, flags).cast()
}

// Share the Windows calls across all pointer types.
#[inline(never)]
unsafe fn heap_alloc(bytes: usize, flags: u32) -> *mut void {
    let p = HeapAlloc(GetProcessHeap(), flags, bytes.max(1));
    if p.is_null() {
        oom()
    }
    p
}

#[inline]
pub(crate) unsafe fn xalloc<T>(bytes: usize) -> *mut T {
    allocate(bytes, HEAP_ZERO_MEMORY)
}
#[inline]
pub(crate) unsafe fn xmalloc<T>(bytes: usize) -> *mut T {
    allocate(bytes, 0)
}
#[inline]
pub(crate) unsafe fn xrealloc<T>(p: *mut T, bytes: usize) -> *mut T {
    if p.is_null() {
        return xmalloc(bytes);
    }
    let grown = HeapReAlloc(GetProcessHeap(), 0, p.cast(), bytes.max(1));
    if grown.is_null() {
        oom()
    }
    grown.cast()
}

#[inline]
pub(crate) unsafe fn release<T>(p: *mut T) {
    heap_free(p.cast());
}

#[inline(never)]
unsafe fn heap_free(p: *mut void) {
    if !p.is_null() {
        HeapFree(GetProcessHeap(), 0, p);
    }
}

#[cfg(feature = "harness")]
mod test_heap {
    use super::*;
    #[no_mangle]
    unsafe extern "C" fn xalloc(size: usize) -> *mut void {
        super::xalloc(size)
    }
    #[no_mangle]
    unsafe extern "C" fn xmalloc(size: usize) -> *mut void {
        super::xmalloc(size)
    }
    #[no_mangle]
    unsafe extern "C" fn xrealloc(block: *mut void, size: usize) -> *mut void {
        super::xrealloc(block, size)
    }
    #[no_mangle]
    unsafe extern "C" fn xfree(block: *mut void) {
        super::release(block);
    }
}

pub(crate) unsafe fn xwcsdup(s: *const u16) -> *mut u16 {
    let len = wide_len(s) + 1;
    let p = xmalloc::<u16>(len * 2);
    core::ptr::copy_nonoverlapping(s, p, len);
    p
}

#[inline]
pub(crate) unsafe fn copy_bytes<T, U>(dst: *mut T, src: *const U, bytes: usize) {
    if bytes != 0 {
        core::ptr::copy_nonoverlapping(src.cast::<u8>(), dst.cast(), bytes);
    }
}
#[inline]
pub(crate) unsafe fn move_bytes<T, U>(dst: *mut T, src: *const U, bytes: usize) {
    if bytes != 0 {
        core::ptr::copy(src.cast::<u8>(), dst.cast(), bytes);
    }
}
#[inline]
pub(crate) unsafe fn set_bytes<T>(dst: *mut T, value: i32, bytes: usize) {
    if bytes != 0 {
        core::ptr::write_bytes(dst.cast::<u8>(), value as u8, bytes);
    }
}

#[inline]
pub(crate) unsafe fn erase<T>(dst: *mut T, bytes: usize) {
    erase_bytes(dst.cast(), bytes);
}

// Use volatile writes even when the buffer is about to go out of scope.
// Windows x64 guarantees SSE2. A scalar prefix and tail keep vector writes
// aligned and strictly inside the caller's allocation.
#[inline(never)]
unsafe fn erase_bytes(mut p: *mut u8, bytes: usize) {
    let end = p.add(bytes);
    while p != end && !p.cast::<__m128i>().is_aligned() {
        p.write_volatile(0);
        p = p.add(1);
    }
    while end.offset_from_unsigned(p) >= 16 {
        p.cast::<__m128i>().write_volatile(_mm_setzero_si128());
        p = p.add(16);
    }
    while p != end {
        p.write_volatile(0);
        p = p.add(1);
    }
}

pub(crate) struct Secret<const N: usize>(pub(crate) [u16; N]);

impl<const N: usize> Drop for Secret<N> {
    fn drop(&mut self) {
        // SAFETY: this is the whole buffer, exclusively owned until drop returns.
        unsafe { erase(self.0.as_mut_ptr(), size_of::<[u16; N]>()) }
    }
}

#[inline]
pub(crate) unsafe fn memchr(start: *const void, c: i32, len: usize) -> *mut void {
    for i in 0..len {
        let p = start.cast::<u8>().add(i);
        if *p == c as u8 {
            return p.cast_mut().cast();
        }
    }
    null_mut()
}

#[inline]
pub(crate) unsafe fn arena_alloc(arena: *mut Arena, size: usize) -> *mut void {
    let bytes = (size + 15) & !15;
    let block = (*arena).head;
    if block.is_null() || (*block).cap - (*block).used < bytes {
        return arena_grow(arena, bytes);
    }
    let allocation = block.add(1).cast::<u8>().add((*block).used);
    (*block).used += bytes;
    allocation.cast()
}

#[inline(never)]
unsafe fn arena_grow(arena: *mut Arena, bytes: usize) -> *mut void {
    // Cap ordinary blocks just below 8 KiB. Large strings still fit in a single allocation.
    let next = (*arena).head;
    let limit = if next.is_null() { 4096 } else { ((*next).cap * 2).min(8064) };
    let cap = limit.max(bytes);
    let block = xmalloc::<ArenaBlock>(size_of::<ArenaBlock>() + cap);
    block.write(ArenaBlock { next, used: bytes, cap });
    (*arena).head = block;
    block.add(1).cast()
}

pub(crate) unsafe fn arena_free(arena: *mut Arena) {
    // The arena header itself may live inside the first block.
    let mut p = core::mem::replace(&mut (*arena).head, null_mut());
    while !p.is_null() {
        let next = (*p).next;
        release(p);
        p = next;
    }
}
