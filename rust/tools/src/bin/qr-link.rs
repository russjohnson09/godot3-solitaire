//! Prints a URL as a scannable QR code in the terminal - the phone
//! reads it straight off the screen to open a link (e.g. a
//! serve-file share of a debug APK). `--png <path>` writes a PNG
//! instead, for terminals where the ASCII render does not scan.
//!
//! Usage:
//!   ./scripts/qr-link.sh <url> [--png <path>]

use std::env;
use std::path::Path;
use std::process::ExitCode;

fn main() -> ExitCode {
    let mut args = env::args().skip(1);
    let Some(url) = args.next() else {
        eprintln!("usage: qr-link <url> [--png <path>]");
        return ExitCode::FAILURE;
    };
    if args.next().as_deref() == Some("--png") {
        let Some(png) = args.next() else {
            eprintln!("usage: qr-link <url> [--png <path>]");
            return ExitCode::FAILURE;
        };
        match solitaire_tools::write_qr_png(&url, Path::new(&png), 500) {
            Ok(()) => println!("wrote {png}"),
            Err(err) => {
                eprintln!("error: {err}");
                return ExitCode::FAILURE;
            }
        }
    } else if let Err(err) = solitaire_tools::print_qr(&url) {
        eprintln!("error: {err}");
        return ExitCode::FAILURE;
    }
    println!("{url}");
    ExitCode::SUCCESS
}
