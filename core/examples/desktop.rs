//! The desktop page with the real core, on a computer: `cargo run --example desktop -- DIR PORT [PICTURES]`.
//! DIR keeps the certificate, the collections and the mocks. Nothing is captured; requests sent from
//! the page fill the list. PICTURES, a folder of PNG screens, makes up steps from one of
//! them to the next. Prints the login code. Stops when its input ends.
use std::path::Path;
use std::time::Duration;

use netsieve_core::api;
use netsieve_core::api::model::{AppInfo, FlowDetail, FlowSummary, Header};
use netsieve_core::engine::ENGINE;
use netsieve_core::steps::{NoShot, Side};
use netsieve_core::store::Part;

fn main() {
    let mut args = std::env::args().skip(1);
    let dir = args.next().expect("folder for the data");
    let port = args.next().and_then(|p| p.parse().ok()).unwrap_or(8899);
    std::fs::create_dir_all(&dir).unwrap();
    api::core_init(dir).unwrap();
    let info = api::desktop_start(port, false, false).unwrap();
    println!("http://127.0.0.1:{port}/ code {}", info.code);
    if let Some(pictures) = args.next() {
        walk(Path::new(&pictures));
        println!("steps: {}", ENGINE.store.steps.list().len());
    }
    let _ = std::io::read_to_string(std::io::stdin());
}

/// A made-up buyer goes through a made-up shop. The last screen does not let itself be filmed.
fn walk(pictures: &Path) {
    let mut screens: Vec<_> = std::fs::read_dir(pictures).unwrap().map(|f| f.unwrap().path()).filter(|p| p.extension().is_some_and(|e| e == "png")).collect();
    screens.sort();
    let screens: Vec<Vec<u8>> = screens.iter().map(|p| std::fs::read(p).unwrap()).collect();
    let asked: [&[(&str, &str, &str)]; 5] = [
        &[("GET", "/v2/flags", ""), ("GET", "/v2/catalog?page=1&sort=price", ""), ("GET", "/v2/profile", ""), ("POST", "/v2/login", r#"{"login":"test","password":"Tr0ub4dor-3x"}"#)],
        &[("GET", "/v2/items/TEA-01", "")],
        &[("POST", "/v2/cart", r#"{"sku":"TEA-01","qty":2}"#)],
        &[("GET", "/v2/addresses/3107", ""), ("GET", "/v2/profile", "")],
        &[("POST", "/v2/orders", r#"{"cart":7,"pay":"card"}"#), ("GET", "/v2/orders/A-20417", "")],
    ];
    ENGINE.store.film(true);
    for (i, two) in screens.windows(2).enumerate() {
        ENGINE.store.steps.screen_changed(now());
        let ids: Vec<i64> = asked[i % asked.len()].iter().map(ask).collect();
        let step = ENGINE.store.steps.list().last().expect("a step").id;
        std::thread::sleep(Duration::from_millis(100));
        ids.iter().for_each(|id| ENGINE.store.finish(*id));
        let picture = |bytes: &Vec<u8>| {
            let side = |at: usize| i32::from_be_bytes(bytes[at..at + 4].try_into().unwrap());
            Ok((side(16), side(20), bytes.clone()))
        };
        ENGINE.store.put_shot(step, Side::Before, picture(&two[0]));
        let last = i + 2 == screens.len();
        ENGINE.store.put_shot(step, Side::After, if last { Err(NoShot::Protected) } else { picture(&two[1]) });
        std::thread::sleep(Duration::from_millis(1200));
    }
    ENGINE.store.film(false);
}

fn ask((method, path, sent): &(&str, &str, &str)) -> i64 {
    let head = |name: &str, value: &str| Header { name: name.into(), value: value.into() };
    let summary = FlowSummary {
        method: (*method).into(),
        scheme: "https".into(),
        host: "api.shop.example".into(),
        port: 443,
        path: (*path).into(),
        started_ms: now(),
        protocol: "HTTP/2".into(),
        status: Some(200),
        content_type: Some("application/json".into()),
        app: Some(AppInfo { uid: 10123, package: "com.example.shop".into(), label: "Demo Shop".into() }),
        ..Default::default()
    };
    let id = ENGINE.store.create(FlowDetail {
        url: format!("https://api.shop.example{path}"),
        summary,
        request_headers: vec![head("authorization", "Bearer test-token-0123456789abcdef"), head("content-type", "application/json")],
        response_headers: vec![head("content-type", "application/json")],
        ..Default::default()
    });
    ENGINE.store.append_body(id, Part::Request, sent.as_bytes());
    ENGINE.store.append_body(id, Part::Response, br#"{"ok":true,"total":129.5,"currency":"USD"}"#);
    id
}

fn now() -> i64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap().as_millis() as i64
}
