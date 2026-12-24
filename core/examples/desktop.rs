//! The desktop page with the real core, on a computer: `cargo run --example desktop -- DIR PORT`.
//! DIR keeps the certificate, the collections and the mocks. Nothing is captured; requests sent from
//! the page fill the list. Prints the login code. Stops when its input ends.
use netsieve_core::api;

fn main() {
    let mut args = std::env::args().skip(1);
    let dir = args.next().expect("folder for the data");
    let port = args.next().and_then(|p| p.parse().ok()).unwrap_or(8899);
    std::fs::create_dir_all(&dir).unwrap();
    api::core_init(dir).unwrap();
    let info = api::desktop_start(port, false, false).unwrap();
    println!("http://127.0.0.1:{port}/ code {}", info.code);
    let _ = std::io::read_to_string(std::io::stdin());
}
