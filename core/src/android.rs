//! Calls into the Kotlin host: which app owns a connection, the desktop mode stopping by itself.
//! Kotlin loads this library with `System.loadLibrary` first, so `JNI_OnLoad` runs on a thread
//! that sees the app's class loader and the bridge class can be kept as a global reference.

use std::net::SocketAddr;

use crate::api::model::AppInfo;

#[cfg(target_os = "android")]
mod imp {
    use super::*;
    use crate::steps::{NoShot, Side};
    use jni::objects::{GlobalRef, JByteArray, JClass, JLongArray, JObject, JString, JValue};
    use jni::sys::{jboolean, jint, jlong, JNI_VERSION_1_6};
    use jni::JavaVM;
    use once_cell::sync::OnceCell;
    use parking_lot::Mutex;
    use std::collections::HashMap;
    use std::ffi::c_void;

    static VM: OnceCell<JavaVM> = OnceCell::new();
    static BRIDGE: OnceCell<GlobalRef> = OnceCell::new();
    static UID_CACHE: once_cell::sync::Lazy<Mutex<HashMap<i32, AppInfo>>> =
        once_cell::sync::Lazy::new(|| Mutex::new(HashMap::new()));

    const BRIDGE_CLASS: &str = "io/github/flesh91/httpsapsan/NativeBridge";

    #[no_mangle]
    pub extern "system" fn JNI_OnLoad(vm: JavaVM, _reserved: *mut c_void) -> jint {
        android_logger::init_once(
            android_logger::Config::default()
                .with_tag("HttpSapsanCore")
                .with_max_level(log::LevelFilter::Info),
        );
        if let Ok(mut env) = vm.get_env() {
            match env.find_class(BRIDGE_CLASS) {
                Ok(cls) => {
                    if let Ok(global) = env.new_global_ref(cls) {
                        let _ = BRIDGE.set(global);
                    }
                }
                Err(_) => {
                    let _ = env.exception_clear();
                    log::warn!("bridge class not found");
                }
            }
        }
        let _ = VM.set(vm);
        JNI_VERSION_1_6
    }

    /// Called from the VpnService when the user stops capture from the notification or the
    /// system revokes the VPN while no Flutter UI is attached.
    #[no_mangle]
    pub extern "system" fn Java_io_github_flesh91_httpsapsan_NativeBridge_stopCapture(
        _env: jni::JNIEnv,
        _class: JClass,
    ) {
        crate::api::stop_capture();
    }

    /// The desktop mode's "Turn off" in its notification, and its service going away: stops the
    /// server if it is still `generation` (any server when negative).
    #[no_mangle]
    pub extern "system" fn Java_io_github_flesh91_httpsapsan_NativeBridge_stopDesktop(
        _env: jni::JNIEnv,
        _class: JClass,
        generation: jlong,
    ) -> jboolean {
        let generation = u64::try_from(generation).ok();
        crate::web::stop_if(generation).is_some() as jboolean
    }

    /// The phone's Wi-Fi as "IPv4 address/prefix" ("192.168.1.23/24"), "" without Wi-Fi; from the
    /// desktop service's network callback. The prefix keeps out every other network.
    #[no_mangle]
    pub extern "system" fn Java_io_github_flesh91_httpsapsan_NativeBridge_setDesktopWifi(
        mut env: jni::JNIEnv,
        _class: JClass,
        address: JString,
    ) {
        let text: String = env.get_string(&address).map(Into::into).unwrap_or_default();
        crate::web::set_wifi(crate::web::parse_wifi(&text));
    }

    /// The held requests for their notification (JSON), once they change from generation `since` or
    /// after `timeout_ms`. Blocks: from the notifier's own thread only.
    #[no_mangle]
    pub extern "system" fn Java_io_github_flesh91_httpsapsan_NativeBridge_interceptWait<'local>(
        env: jni::JNIEnv<'local>,
        _class: JClass<'local>,
        since: jlong,
        timeout_ms: jlong,
    ) -> JString<'local> {
        let engine = &crate::engine::ENGINE;
        let wait = std::time::Duration::from_millis(timeout_ms.max(0) as u64);
        let text = engine.runtime.block_on(engine.intercept.wait_notify(since, wait));
        env.new_string(text).unwrap_or_default()
    }

    /// The notification can pop up now and shows what is held: it counts as someone watching.
    #[no_mangle]
    pub extern "system" fn Java_io_github_flesh91_httpsapsan_NativeBridge_interceptHeartbeat(
        _env: jni::JNIEnv,
        _class: JClass,
    ) {
        crate::engine::ENGINE.intercept.heartbeat("notification");
    }

    /// A button of that notification, see `Intercept::decide_notified`.
    #[no_mangle]
    pub extern "system" fn Java_io_github_flesh91_httpsapsan_NativeBridge_interceptDecide(
        mut env: jni::JNIEnv,
        _class: JClass,
        hid: jlong,
        action: JString,
    ) -> jboolean {
        let action: String = env.get_string(&action).map(Into::into).unwrap_or_default();
        crate::engine::ENGINE.intercept.decide_notified(hid, &action) as jboolean
    }

    /// The desktop server for its notification, see `web::status_line`.
    #[no_mangle]
    pub extern "system" fn Java_io_github_flesh91_httpsapsan_NativeBridge_desktopStatus<'local>(
        env: jni::JNIEnv<'local>,
        _class: JClass<'local>,
    ) -> JString<'local> {
        env.new_string(crate::web::status_line()).unwrap_or_default()
    }

    /// Tells the host that the core is stopping desktop server `generation` by itself (`reason`
    /// "idle": nobody used it for an hour), so it can turn the setting off and end the
    /// notification. Called just before the server goes.
    pub fn desktop_stopping(generation: i64, reason: &str) {
        let (Some(vm), Some(bridge)) = (VM.get(), BRIDGE.get()) else { return };
        let Ok(mut env) = vm.attach_current_thread_permanently() else { return };
        let cls: &JClass = bridge.as_obj().into();
        let Ok(r) = env.new_string(reason) else { return };
        let _ = env.call_static_method(
            cls,
            "desktopStopping",
            "(JLjava/lang/String;)V",
            &[JValue::Long(generation), JValue::Object(&r)],
        );
        let _ = env.delete_local_ref(r);
        if env.exception_check().unwrap_or(false) {
            let _ = env.exception_clear();
        }
    }

    /// Whether `package` accepts a user certificate, see `app_trust::UserCaTrust`.
    pub fn user_ca_trust(package: &str) -> Option<String> {
        ask("userCaTrust", package)
    }

    /// The phone's model and its Android: "Samsung SM-A266B, Android 16".
    pub fn phone() -> Option<String> {
        ask("phone", "")
    }

    pub fn app_version(package: &str) -> Option<String> {
        ask("appVersion", package)
    }

    /// Calls a bridge method that takes a package name and answers with a text.
    fn ask(method: &str, package: &str) -> Option<String> {
        let vm = VM.get()?;
        let bridge = BRIDGE.get()?;
        let mut env = vm.attach_current_thread_permanently().ok()?;
        let cls: &JClass = bridge.as_obj().into();
        let p = env.new_string(package).ok()?;
        let state = env
            .call_static_method(cls, method, "(Ljava/lang/String;)Ljava/lang/String;", &[JValue::Object(&p)])
            .and_then(|v| v.l())
            .ok()
            .filter(|o: &JObject| !o.is_null())
            .and_then(|o| {
                let js = JString::from(o);
                // The bridge declares it as a String. The checked `get_string` would leave two
                // local references per call behind: these threads stay attached, so nothing frees them.
                let text: Option<String> = unsafe { env.get_string_unchecked(&js) }.ok().map(Into::into);
                let _ = env.delete_local_ref(js);
                text
            });
        let _ = env.delete_local_ref(p);
        if env.exception_check().unwrap_or(false) {
            let _ = env.exception_clear();
        }
        state
    }

    /// The screen is filmed for the steps from now on, or no more (ScreenFilmService).
    #[no_mangle]
    pub extern "system" fn Java_io_github_flesh91_httpsapsan_NativeBridge_filming(
        _env: jni::JNIEnv,
        _class: JClass,
        on: jboolean,
    ) {
        crate::engine::ENGINE.store.film(on != 0);
    }

    /// The screen looks different from `at_ms` on.
    #[no_mangle]
    pub extern "system" fn Java_io_github_flesh91_httpsapsan_NativeBridge_screenChanged(
        _env: jni::JNIEnv,
        _class: JClass,
        at_ms: jlong,
    ) {
        crate::engine::ENGINE.store.steps.screen_changed(at_ms);
    }

    /// The frames to keep, three numbers each: the step, 0 before or 1 after, the time. See
    /// `Steps::wait`. Blocks: from the film's own thread only.
    #[no_mangle]
    pub extern "system" fn Java_io_github_flesh91_httpsapsan_NativeBridge_framesWanted<'local>(
        env: jni::JNIEnv<'local>,
        _class: JClass<'local>,
        timeout_ms: jlong,
    ) -> JLongArray<'local> {
        let wait = std::time::Duration::from_millis(timeout_ms.max(0) as u64);
        let wanted: Vec<jlong> = crate::engine::ENGINE
            .store
            .steps
            .wait(wait)
            .iter()
            .flat_map(|s| [s.step, (s.side == Side::After) as jlong, s.at_ms])
            .collect();
        let Ok(out) = env.new_long_array(wanted.len() as jint) else { return JObject::null().into() };
        let _ = env.set_long_array_region(&out, 0, &wanted);
        out
    }

    /// The picture asked for (WebP); null: the app was not on the screen, or `secret`: it does not
    /// let it be filmed.
    #[no_mangle]
    pub extern "system" fn Java_io_github_flesh91_httpsapsan_NativeBridge_putFrame(
        env: jni::JNIEnv,
        _class: JClass,
        step: jlong,
        after: jboolean,
        width: jint,
        height: jint,
        picture: JByteArray,
        secret: jboolean,
    ) {
        let side = if after != 0 { Side::After } else { Side::Before };
        let shot = if !picture.is_null() {
            env.convert_byte_array(&picture).map(|bytes| (width, height, bytes)).map_err(|_| NoShot::Hidden)
        } else if secret != 0 {
            Err(NoShot::Protected)
        } else {
            Err(NoShot::Hidden)
        };
        crate::engine::ENGINE.store.put_shot(step, side, shot);
    }

    /// HAR of every flow, for the adb-only debug dump (see DebugDumpReceiver).
    #[no_mangle]
    pub extern "system" fn Java_io_github_flesh91_httpsapsan_NativeBridge_exportHar<'local>(
        env: jni::JNIEnv<'local>,
        _class: JClass<'local>,
    ) -> JString<'local> {
        env.new_string(crate::api::export_har(Vec::new())).unwrap_or_default()
    }

    pub fn owner_app(src: SocketAddr, dst: SocketAddr) -> Option<AppInfo> {
        let vm = VM.get()?;
        let bridge = BRIDGE.get()?;
        let mut env = vm.attach_current_thread_permanently().ok()?;
        let cls: &JClass = bridge.as_obj().into();
        let s = env.new_string(src.ip().to_string()).ok()?;
        let d = env.new_string(dst.ip().to_string()).ok()?;
        let uid = env
            .call_static_method(
                cls,
                "ownerUid",
                "(Ljava/lang/String;ILjava/lang/String;I)I",
                &[
                    JValue::Object(&s),
                    JValue::Int(src.port() as i32),
                    JValue::Object(&d),
                    JValue::Int(dst.port() as i32),
                ],
            )
            .and_then(|v| v.i())
            .ok();
        let _ = env.delete_local_ref(s);
        let _ = env.delete_local_ref(d);
        if env.exception_check().unwrap_or(false) {
            let _ = env.exception_clear();
            return None;
        }
        let uid = uid.filter(|u| *u >= 0)?;
        if let Some(found) = UID_CACHE.lock().get(&uid) {
            return Some(found.clone());
        }
        let info = env
            .call_static_method(cls, "describeUid", "(I)Ljava/lang/String;", &[JValue::Int(uid)])
            .and_then(|v| v.l())
            .ok()
            .filter(|o: &JObject| !o.is_null())
            .and_then(|o| {
                let js = JString::from(o);
                let text: String = env.get_string(&js).ok()?.into();
                Some(text)
            });
        if env.exception_check().unwrap_or(false) {
            let _ = env.exception_clear();
        }
        let (package, label) = info
            .as_deref()
            .and_then(|t| t.split_once('\t'))
            .map(|(p, l)| (p.to_owned(), l.to_owned()))
            .unwrap_or_else(|| (format!("uid:{uid}"), format!("UID {uid}")));
        let app = AppInfo { uid, package, label };
        UID_CACHE.lock().insert(uid, app.clone());
        Some(app)
    }
}

#[cfg(target_os = "android")]
pub use imp::{app_version, desktop_stopping, owner_app, phone, user_ca_trust};

#[cfg(all(not(target_os = "android"), not(test)))]
pub fn owner_app(_src: SocketAddr, _dst: SocketAddr) -> Option<AppInfo> {
    None
}

#[cfg(all(not(target_os = "android"), not(test)))]
pub fn user_ca_trust(_package: &str) -> Option<String> {
    None
}

#[cfg(all(not(target_os = "android"), test))]
pub use test_host::{owner_app, user_ca_trust};

/// The host's answers in tests: the app behind a server address, what it trusts.
#[cfg(all(not(target_os = "android"), test))]
pub mod test_host {
    use super::*;
    use once_cell::sync::Lazy;
    use parking_lot::Mutex;
    use std::collections::HashMap;

    static APPS: Lazy<Mutex<HashMap<SocketAddr, String>>> = Lazy::new(Default::default);

    pub fn set_app(dst: SocketAddr, package: &str) {
        APPS.lock().insert(dst, package.into());
    }

    static TRUST: Lazy<Mutex<HashMap<String, String>>> = Lazy::new(Default::default);

    pub fn set_trust(package: &str, trust: &str) {
        TRUST.lock().insert(package.into(), trust.into());
    }

    pub fn user_ca_trust(package: &str) -> Option<String> {
        TRUST.lock().get(package).cloned()
    }

    pub fn owner_app(_src: SocketAddr, dst: SocketAddr) -> Option<AppInfo> {
        APPS.lock().get(&dst).map(|p| AppInfo { uid: 10_001, package: p.clone(), label: p.clone() })
    }
}

#[cfg(not(target_os = "android"))]
pub fn desktop_stopping(_generation: i64, _reason: &str) {}

#[cfg(not(target_os = "android"))]
pub fn phone() -> Option<String> {
    None
}

#[cfg(not(target_os = "android"))]
pub fn app_version(_package: &str) -> Option<String> {
    None
}
