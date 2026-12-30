//! Prints a URL as a scannable QR code in the terminal - the phone
//! reads it straight off the screen to open a link (e.g. the
//! `python -m http.server` share of a debug APK). Output is plain
//! ASCII so it renders in any console, no unicode block chars: light
//! modules print `##` and dark modules print `  `, which renders as
//! a correct (dark-on-light) QR on a dark terminal background.
//!
//! Usage:
//!   ./scripts/qr-link.sh <url>

use std::env;
use std::process::ExitCode;

// Quiet zone: QR readers need a light margin around the matrix.
const BORDER_MODULES: usize = 2;
const DARK: &str = "##";
const LIGHT: &str = "  ";

fn main() -> ExitCode {
    let url = match env::args().nth(1) {
        Some(url) => url,
        None => {
            eprintln!("usage: qr-link <url>");
            return ExitCode::FAILURE;
        }
    };

    let code = match qrcode::QrCode::new(url.as_bytes()) {
        Ok(code) => code,
        Err(err) => {
            eprintln!("error: could not encode '{url}' as a QR code: {err}");
            return ExitCode::FAILURE;
        }
    };

    let width = code.width();
    let colors = code.into_colors();
    let blank_line = LIGHT.repeat(width + BORDER_MODULES * 2);
    for _ in 0..BORDER_MODULES {
        println!("{blank_line}");
    }
    for y in 0..width {
        print!("{}", LIGHT.repeat(BORDER_MODULES));
        for x in 0..width {
            match colors[y * width + x] {
                qrcode::Color::Dark => print!("{LIGHT}"),
                qrcode::Color::Light => print!("{DARK}"),
            }
        }
        println!("{}", LIGHT.repeat(BORDER_MODULES));
    }
    for _ in 0..BORDER_MODULES {
        println!("{blank_line}");
    }
    println!("{url}");
    ExitCode::SUCCESS
}
