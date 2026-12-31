//! Shared helpers for the solitaire-tools bins.

/// Prints `text` as a scannable QR code on stdout. Plain ASCII only:
/// light modules print `##` and dark modules print `  `, which
/// renders as a correct (dark-on-light) QR on a dark terminal
/// background. Returns an error string instead of panicking so the
/// workspace lints (`clippy::panic`, `unwrap_used`) stay clean.
pub fn print_qr(text: &str) -> Result<(), String> {
    const BORDER_MODULES: usize = 2;
    const DARK: &str = "##";
    const LIGHT: &str = "  ";

    let code = qrcode::QrCode::new(text.as_bytes())
        .map_err(|err| format!("could not encode '{text}' as a QR code: {err}"))?;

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
    Ok(())
}

/// Renders `text` as a QR PNG at `path` (scaled up to at least
/// `min_px` on a side so phone cameras read it easily).
pub fn write_qr_png(text: &str, path: &std::path::Path, min_px: u32) -> Result<(), String> {
    let code = qrcode::QrCode::new(text.as_bytes())
        .map_err(|err| format!("could not encode '{text}' as a QR code: {err}"))?;
    let image = code
        .render::<image::Luma<u8>>()
        .min_dimensions(min_px, min_px)
        .build();
    if let Some(dir) = path.parent() {
        std::fs::create_dir_all(dir)
            .map_err(|err| format!("could not create {}: {err}", dir.display()))?;
    }
    image
        .save(path)
        .map_err(|err| format!("could not write {}: {err}", path.display()))
}

