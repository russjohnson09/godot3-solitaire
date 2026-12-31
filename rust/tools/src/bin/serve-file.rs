//! Serves a single file over HTTP on the LAN so a phone can download
//! it in a browser - the debug APK delivery path. Std-only; a
//! TcpListener and a hand-rolled response are plenty for GET of one
//! file. Prints the URL plus a QR code to scan on startup.
//!
//! Usage:
//!   ./scripts/serve-file.sh <file> [port]
//!   # then open http://<this-pc>:8000/<filename> on the phone
//!
//! Ctrl-C to stop. Windows Firewall may need an allow rule for the
//! port the first time (inbound TCP).

use std::env;
use std::fs;
use std::io::{BufRead, BufReader, Write};
use std::net::{TcpListener, TcpStream, UdpSocket};
use std::path::Path;
use std::process::ExitCode;
use std::thread;

const DEFAULT_PORT: u16 = 8000;

fn main() -> ExitCode {
    let mut args = env::args().skip(1);
    let Some(path) = args.next() else {
        eprintln!("usage: serve-file <file> [port]");
        return ExitCode::FAILURE;
    };
    let port = match args.next() {
        Some(arg) => match arg.parse::<u16>() {
            Ok(port) => port,
            Err(_) => {
                eprintln!("error: '{arg}' is not a port");
                return ExitCode::FAILURE;
            }
        },
        None => DEFAULT_PORT,
    };

    let file_name = match Path::new(&path).file_name().and_then(|n| n.to_str()) {
        Some(name) => name.to_string(),
        None => {
            eprintln!("error: '{path}' has no usable file name");
            return ExitCode::FAILURE;
        }
    };
    if fs::metadata(&path).is_err() {
        eprintln!("error: no such file: {path}");
        return ExitCode::FAILURE;
    }

    let lan_ip = local_ip().unwrap_or_else(|| "127.0.0.1".to_string());
    let url = format!("http://{lan_ip}:{port}/{file_name}");

    let listener = match TcpListener::bind(("0.0.0.0", port)) {
        Ok(listener) => listener,
        Err(err) => {
            eprintln!("error: cannot bind :{port}: {err}");
            return ExitCode::FAILURE;
        }
    };

    println!("serving {path} at {url}  (Ctrl-C to stop)");
    let qr_path = Path::new("logs").join(format!("{file_name}.qr.png"));
    match solitaire_tools::write_qr_png(&url, &qr_path, 500) {
        Ok(()) => println!("scan me: {}", qr_path.display()),
        Err(err) => eprintln!("warning: {err}"),
    }

    for stream in listener.incoming() {
        match stream {
            Ok(stream) => {
                let path = path.clone();
                let file_name = file_name.clone();
                thread::spawn(move || handle(stream, &path, &file_name));
            }
            Err(err) => eprintln!("warning: accept failed: {err}"),
        }
    }
    ExitCode::SUCCESS
}

/// Outbound-interface trick: a UDP "connect" sends nothing but makes
/// the OS pick the route, so local_addr() is the LAN-facing address.
fn local_ip() -> Option<String> {
    let socket = UdpSocket::bind("0.0.0.0:0").ok()?;
    socket.connect("8.8.8.8:80").ok()?;
    Some(socket.local_addr().ok()?.ip().to_string())
}

fn handle(mut stream: TcpStream, path: &str, file_name: &str) {
    let mut reader = BufReader::new(match stream.try_clone() {
        Ok(clone) => clone,
        Err(_) => return,
    });
    let mut request_line = String::new();
    if reader.read_line(&mut request_line).is_err() {
        return;
    }
    // "/" goes straight to the file too - one less thing to type.
    let wanted = request_line.starts_with("GET / ")
        || request_line.starts_with(&format!("GET /{file_name} "));
    if wanted {
        println!("{request_line}");
        let _ = send_file(&mut stream, path);
    } else {
        let _ = send_not_found(&mut stream);
    }
    let _ = stream.shutdown(std::net::Shutdown::Both);
}

fn send_file(stream: &mut TcpStream, path: &str) -> std::io::Result<()> {
    let mut file = fs::File::open(path)?;
    let size = file.metadata()?.len();
    let header = format!(
        "HTTP/1.1 200 OK\r\nContent-Type: application/octet-stream\r\n\
         Content-Length: {size}\r\nContent-Disposition: attachment\r\n\r\n"
    );
    stream.write_all(header.as_bytes())?;
    std::io::copy(&mut file, stream)?;
    Ok(())
}

fn send_not_found(stream: &mut TcpStream) -> std::io::Result<()> {
    stream.write_all(
        b"HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n",
    )?;
    Ok(())
}
