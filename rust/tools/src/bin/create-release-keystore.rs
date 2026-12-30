//! Generates the Android release keystore used by the "Android" export preset.
//!
//! Output: <repo>/keystores/release.keystore - gitignored, never commit it.
//! The keystore lives OUTSIDE godot/ on purpose: anything inside the project
//! dir can be bundled into exported .pck/APK files.
//!
//! Policy: one key per project. Sharing a single key across apps works -
//! identity is package+key, so any key can sign any app - but a dedicated
//! key contains a leak to one app and lets this project be handed off
//! without handing over the signing identity of other apps.
//!
//! Usage:
//!   ./scripts/create-release-keystore.sh          (prompts for alias/password)
//!   RELEASE_KEY_ALIAS=mykey RELEASE_KEY_PASSWORD=secret \
//!       ./scripts/create-release-keystore.sh      (non-interactive)
//!
//! Env overrides: RELEASE_KEY_ALIAS, RELEASE_KEY_PASSWORD, RELEASE_KEY_DNAME
//! (default CN=klondike-solitaire), RELEASE_KEYSTORE (output path).

use std::env;
use std::fs;
use std::io::{self, BufRead, Write};
use std::path::{Path, PathBuf};
use std::process::{exit, Command};

fn main() {
    if let Err(message) = run() {
        eprintln!("error: {message}");
        exit(1);
    }
}

fn run() -> Result<(), String> {
    let manifest_dir = PathBuf::from(env!("CARGO_MANIFEST_DIR"));
    let repo_root = manifest_dir
        .parent()
        .and_then(Path::parent)
        .ok_or_else(|| "cannot resolve repo root from rust/tools".to_string())?;

    let keystore_dir = repo_root.join("keystores");
    let keystore = env::var_os("RELEASE_KEYSTORE")
        .map(PathBuf::from)
        .unwrap_or_else(|| keystore_dir.join("release.keystore"));

    let keytool = find_keytool()
        .ok_or_else(|| "keytool not found. Install a JDK or add keytool to PATH.".to_string())?;

    if keystore.exists() {
        return Err(format!(
            "{} already exists - refusing to overwrite",
            keystore.display()
        ));
    }

    let alias = match env::var("RELEASE_KEY_ALIAS") {
        Ok(value) if !value.is_empty() => value,
        _ => {
            let entered = prompt_line("Key alias [release]: ")?;
            if entered.is_empty() {
                "release".to_string()
            } else {
                entered
            }
        }
    };
    let dname = env::var("RELEASE_KEY_DNAME")
        .unwrap_or_else(|_| "CN=klondike-solitaire".to_string());
    let password = match env::var("RELEASE_KEY_PASSWORD") {
        Ok(value) if !value.is_empty() => value,
        _ => {
            let first = prompt_password("Keystore password: ")?;
            let second = prompt_password("Confirm password:  ")?;
            if first != second {
                return Err("passwords do not match".to_string());
            }
            first
        }
    };
    if password.len() < 6 {
        return Err("keytool requires a password of at least 6 characters".to_string());
    }

    fs::create_dir_all(&keystore_dir)
        .map_err(|e| format!("cannot create {}: {e}", keystore_dir.display()))?;

    let status = Command::new(&keytool)
        .arg("-genkeypair")
        .arg("-v")
        .arg("-keystore")
        .arg(&keystore)
        .arg("-alias")
        .arg(&alias)
        .arg("-keyalg")
        .arg("RSA")
        .arg("-keysize")
        .arg("2048")
        .arg("-validity")
        .arg("10000")
        .arg("-storepass")
        .arg(&password)
        .arg("-keypass")
        .arg(&password)
        .arg("-dname")
        .arg(&dname)
        .status()
        .map_err(|e| format!("failed to run {}: {e}", keytool.display()))?;
    if !status.success() {
        return Err(format!("keytool failed: {status}"));
    }

    println!();
    println!("Created: {}", keystore.display());
    println!();
    println!("The preset points at keystores/release.keystore via a relative path");
    println!("(../../keystores/release.keystore from godot/solitaire_godot3/), so");
    println!("set in export_presets.cfg or the editor's Android preset:");
    println!("  Release Keystore: ../../keystores/release.keystore");
    println!("  Release User:     {alias}");
    println!("  Release Password: (the password you entered)");
    println!();
    println!("Back up the keystore AND its password somewhere safe - losing either");
    println!("means you can never update the installed app again.");
    Ok(())
}

fn find_keytool() -> Option<PathBuf> {
    if let Some(paths) = env::var_os("PATH") {
        for dir in env::split_paths(&paths) {
            if let Some(found) = keytool_in(&dir) {
                return Some(found);
            }
        }
    }
    let mut candidates: Vec<PathBuf> = Vec::new();
    if let Some(java_home) = env::var_os("JAVA_HOME") {
        candidates.push(PathBuf::from(java_home).join("bin"));
    }
    candidates.push(PathBuf::from(
        r"C:\Program Files\Eclipse Adoptium\jdk-21.0.8.9-hotspot\bin",
    ));
    candidates.push(PathBuf::from(
        r"C:\Program Files\Android\Android Studio\jbr\bin",
    ));
    candidates.iter().find_map(|dir| keytool_in(dir))
}

fn keytool_in(dir: &Path) -> Option<PathBuf> {
    ["keytool", "keytool.exe"]
        .iter()
        .map(|name| dir.join(name))
        .find(|candidate| candidate.is_file())
}

fn prompt_line(prompt: &str) -> Result<String, String> {
    print!("{prompt}");
    io::stdout().flush().map_err(|e| e.to_string())?;
    let mut line = String::new();
    io::stdin()
        .lock()
        .read_line(&mut line)
        .map_err(|e| e.to_string())?;
    Ok(line.trim_end().to_string())
}

/// Reads a line like `prompt_line` but best-effort disables terminal echo
/// first. `stty` only exists under MSYS/Git Bash; elsewhere input echoes.
fn prompt_password(prompt: &str) -> Result<String, String> {
    print!("{prompt}");
    io::stdout().flush().map_err(|e| e.to_string())?;
    let echo_off = Command::new("stty")
        .arg("-echo")
        .status()
        .map(|status| status.success())
        .unwrap_or(false);
    let mut line = String::new();
    let read_result = io::stdin().lock().read_line(&mut line);
    if echo_off {
        let _ = Command::new("stty").arg("echo").status();
        println!();
    }
    read_result.map_err(|e| e.to_string())?;
    Ok(line.trim_end().to_string())
}
