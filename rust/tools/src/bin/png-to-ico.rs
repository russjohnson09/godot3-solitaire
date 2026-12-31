//! Wrap PNG artwork in a Windows .ico container.
//!
//! An .ico is a small directory header plus one image payload per
//! size; modern Windows accepts PNG payloads, so this is just
//! resizing + byte packing - no raster format conversion.
//!
//!   png-to-ico <source.png> <out.ico>
//!
//! The source is letterboxed onto a square transparent canvas when
//! it is not already square, then emitted at every standard size
//! (256/48/32/16) that is not larger than the source.

use image::imageops::FilterType;
use image::{DynamicImage, GenericImageView, ImageBuffer, ImageFormat, Rgba};
use std::env;
use std::fs;
use std::io::Write;

const SIZES: [u32; 4] = [256, 48, 32, 16];

fn square_canvas(source: &DynamicImage) -> DynamicImage {
    let (w, h) = source.dimensions();
    if w == h {
        return source.clone();
    }
    let side = w.max(h);
    let mut canvas = ImageBuffer::<Rgba<u8>, Vec<u8>>::new(side, side);
    let rgba = source.to_rgba8();
    image::imageops::overlay(&mut canvas, &rgba, ((side - w) / 2) as i64, ((side - h) / 2) as i64);
    DynamicImage::ImageRgba8(canvas)
}

fn run() -> Result<(), String> {
    let args: Vec<String> = env::args().skip(1).collect();
    if args.len() != 2 {
        return Err("usage: png-to-ico <source.png> <out.ico>".to_string());
    }
    let source = image::open(&args[0]).map_err(|e| format!("{}: {e}", args[0]))?;
    let source = square_canvas(&source);
    let src_side = source.width();

    let mut payloads: Vec<(u32, Vec<u8>)> = Vec::new();
    for size in SIZES {
        if size > src_side {
            continue; // never upscale - keep only sizes the art supports
        }
        let resized = if size == src_side {
            source.clone()
        } else {
            source.resize_exact(size, size, FilterType::Lanczos3)
        };
        let mut png = Vec::new();
        resized
            .write_to(&mut std::io::Cursor::new(&mut png), ImageFormat::Png)
            .map_err(|e| e.to_string())?;
        payloads.push((size, png));
    }
    if payloads.is_empty() {
        return Err(format!("{} is smaller than 16x16", args[0]));
    }

    // ICONDIR + ICONDIRENTRY table + payloads.
    let mut ico = Vec::new();
    ico.extend_from_slice(&0u16.to_le_bytes()); // reserved
    ico.extend_from_slice(&1u16.to_le_bytes()); // type: icon
    ico.extend_from_slice(&(payloads.len() as u16).to_le_bytes());
    let mut offset = 6 + 16 * payloads.len() as u32;
    for (size, png) in &payloads {
        let dim = if *size >= 256 { 0 } else { *size as u8 }; // 0 means 256
        ico.push(dim); // width
        ico.push(dim); // height
        ico.push(0); // palette colors
        ico.push(0); // reserved
        ico.extend_from_slice(&1u16.to_le_bytes()); // planes
        ico.extend_from_slice(&32u16.to_le_bytes()); // bits per pixel
        ico.extend_from_slice(&(png.len() as u32).to_le_bytes());
        ico.extend_from_slice(&offset.to_le_bytes());
        offset += png.len() as u32;
    }
    for (_, png) in &payloads {
        ico.extend_from_slice(png);
    }
    fs::File::create(&args[1])
        .and_then(|mut f| f.write_all(&ico))
        .map_err(|e| format!("{}: {e}", args[1]))?;
    println!("png-to-ico: {} -> {} ({} sizes)", args[0], args[1], payloads.len());
    Ok(())
}

fn main() {
    if let Err(e) = run() {
        eprintln!("png-to-ico: {e}");
        std::process::exit(1);
    }
}
