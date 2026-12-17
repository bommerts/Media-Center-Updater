//! The two optional COM queries run on background threads. Keep the apartment
//! alive until all interfaces, BSTRs and VARIANTs from the query have dropped.
use crate::*;
use windows_sys::core::{IUnknown_Vtbl, BSTR};
type Object = *mut void;
type Output = *mut Object;

struct Apartment(bool);
impl Apartment {
    unsafe fn enter() -> Option<Self> {
        let hr = CoInitializeEx(null(), COINIT_MULTITHREADED as u32);
        if hr >= 0 {
            Some(Self(true))
        } else if hr == RPC_E_CHANGED_MODE {
            Some(Self(false))
        } else {
            None
        }
    }
}
impl Drop for Apartment {
    fn drop(&mut self) {
        if self.0 {
            unsafe { CoUninitialize() }
        }
    }
}

struct WideString(BSTR);
impl WideString {
    unsafe fn new(text: *const u16) -> Option<Self> {
        let s = SysAllocString(text);
        if s.is_null() {
            None
        } else {
            Some(Self(s))
        }
    }
}
impl Drop for WideString {
    fn drop(&mut self) {
        unsafe { SysFreeString(self.0) }
    }
}

// Each method writes one owned COM reference on success. T names its vtable.
// The constructors below are only called with the matching IID or result type.
struct Interface<T>(*mut *const T);
impl<T> Interface<T> {
    unsafe fn get(call: impl FnOnce(Output) -> i32) -> Result<Self, i32> {
        let mut p = null_mut();
        let hr = call(&raw mut p);
        if hr != 0 || p.is_null() {
            Err(hr)
        } else {
            Ok(Self(p.cast()))
        }
    }
    unsafe fn create(class: &GUID, iid: &GUID) -> Option<Self> {
        Self::get(|p| CoCreateInstance(class, null_mut(), CLSCTX_INPROC_SERVER, iid, p)).ok()
    }
    fn raw(&self) -> Object {
        self.0.cast()
    }
    unsafe fn table(&self) -> &T {
        &**self.0
    }
}
impl<T> Drop for Interface<T> {
    fn drop(&mut self) {
        // All COM interfaces start with IUnknown.
        unsafe {
            let v = *self.0.cast::<*const IUnknown_Vtbl>();
            ((*v).Release)(self.raw());
        }
    }
}

// Only the Windows SDK methods used here are named. Unused slots retain their
// ABI positions. All three Task Scheduler interfaces inherit IDispatch.
#[repr(C)]
struct Dispatch {
    _unknown: IUnknown_Vtbl,
    _dispatch: [usize; 4],
}
#[repr(C)]
struct TaskService {
    _base: Dispatch,
    folder: unsafe extern "system" fn(Object, BSTR, Output) -> i32,
    _running_and_new: [usize; 2],
    connect: unsafe extern "system" fn(Object, VARIANT, VARIANT, VARIANT, VARIANT) -> i32,
}
#[repr(C)]
struct TaskFolder {
    _base: Dispatch,
    _folder_methods: [usize; 6],
    task: unsafe extern "system" fn(Object, BSTR, Output) -> i32,
}
#[repr(C)]
struct RegisteredTask {
    _base: Dispatch,
    _name_path_state: [usize; 3],
    enabled: unsafe extern "system" fn(Object, *mut i16) -> i32,
}

unsafe fn read_task(name: *const u16) -> Option<bool> {
    const CLASS: GUID = GUID::from_u128(0x0f87369f_a4e5_4cfc_bd3e_73e6154572dd);
    const IID: GUID = GUID::from_u128(0x2faba4c7_4da9_4013_9697_20cc3fd40f85);
    let _com = Apartment::enter()?;
    let root = WideString::new(w!("\\"))?;
    let path = WideString::new(name)?;
    let service = Interface::<TaskService>::create(&CLASS, &IID)?;
    let empty: VARIANT = zeroed();
    if (service.table().connect)(service.raw(), empty, empty, empty, empty) < 0 {
        return None;
    }
    let folder = Interface::<TaskFolder>::get(|p| (service.table().folder)(service.raw(), root.0, p)).ok()?;
    let task = match Interface::<RegisteredTask>::get(|p| (folder.table().task)(folder.raw(), path.0, p)) {
        Ok(t) => t,
        Err(code) if code == hresult_from_win32(ERROR_FILE_NOT_FOUND) => return Some(false),
        _ => return None,
    };
    let mut enabled = 0;
    ((task.table().enabled)(task.raw(), &raw mut enabled) >= 0).then_some(enabled != 0)
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn task_enabled(name: *const u16) -> i32 {
    match read_task(name) {
        Some(true) => STARTUP_ON,
        Some(false) => STARTUP_OFF,
        None => STARTUP_UNKNOWN,
    }
}

// WMI fallback for the Windows process query. These interfaces inherit IUnknown.
#[repr(C)]
struct Locator {
    _base: IUnknown_Vtbl,
    connect: unsafe extern "system" fn(Object, BSTR, BSTR, BSTR, BSTR, i32, BSTR, Object, Output) -> i32,
}
#[repr(C)]
struct Services {
    _base: IUnknown_Vtbl,
    _namespace_and_async: [usize; 3],
    get_object: unsafe extern "system" fn(Object, BSTR, i32, Object, Output, Output) -> i32,
}
#[repr(C)]
struct CallResult {
    _base: IUnknown_Vtbl,
    result: unsafe extern "system" fn(Object, i32, Output) -> i32,
}
#[repr(C)]
struct ProcessInfo {
    _base: IUnknown_Vtbl,
    _qualifiers: usize,
    property: unsafe extern "system" fn(Object, *const u16, i32, *mut VARIANT, *mut i32, *mut i32) -> i32,
}
struct Property(VARIANT);
impl Drop for Property {
    fn drop(&mut self) {
        unsafe {
            VariantClear(&raw mut self.0);
        }
    }
}

unsafe fn process_options(id: u32) -> Option<*mut u16> {
    const CLASS: GUID = GUID::from_u128(0x4590f811_1d3a_11d0_891f_00aa004b2e24);
    const IID: GUID = GUID::from_u128(0xdc12a687_737f_11cf_884d_00aa004b2e24);
    let _com = Apartment::enter()?;
    let locator = Interface::<Locator>::create(&CLASS, &IID)?;
    let space = WideString::new(w!("ROOT\\CIMV2"))?;
    let mut path = [0u16; 64];
    wide_format(path.as_mut_ptr(), path.len(), &[Text(w!("Win32_Process.Handle=\"")), Unsigned(id), Unit(34)]);
    let object = WideString::new(path.as_ptr())?;
    let services = Interface::<Services>::get(|p| {
        (locator.table().connect)(
            locator.raw(),
            space.0,
            null(),
            null(),
            null(),
            WBEM_FLAG_CONNECT_USE_MAX_WAIT,
            null(),
            null_mut(),
            p,
        )
    })
    .ok()?;
    if CoSetProxyBlanket(
        services.raw(),
        RPC_C_AUTHN_WINNT,
        RPC_C_AUTHZ_NONE,
        null(),
        RPC_C_AUTHN_LEVEL_CALL,
        RPC_C_IMP_LEVEL_IMPERSONATE,
        null(),
        EOAC_NONE as u32,
    ) < 0
    {
        return None;
    }
    let call = Interface::<CallResult>::get(|p| {
        (services.table().get_object)(
            services.raw(),
            object.0,
            WBEM_FLAG_RETURN_IMMEDIATELY,
            null_mut(),
            null_mut(),
            p,
        )
    })
    .ok()?;
    let process = Interface::<ProcessInfo>::get(|p| (call.table().result)(call.raw(), 20_000, p)).ok()?;
    let mut value = Property(zeroed());
    if (process.table().property)(process.raw(), w!("CommandLine"), 0, &raw mut value.0, null_mut(), null_mut()) < 0
    {
        return None;
    }
    let result = &value.0.Anonymous.Anonymous;
    if result.vt != VT_BSTR {
        return None;
    }
    let text = result.Anonymous.bstrVal;
    if text.is_null() || *text == 0 {
        None
    } else {
        Some(xwcsdup(text))
    }
}

#[cfg_attr(feature = "harness", no_mangle)]
pub(crate) unsafe extern "system" fn proc_wmi_command_line(id: u32, out: *mut *mut u16) -> bool {
    *out = process_options(id).unwrap_or(null_mut());
    !(*out).is_null()
}
