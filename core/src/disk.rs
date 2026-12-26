//! Files of the app that must be whole after a crash, a power cut or a full disk.

use std::io::Write;
use std::path::{Path, PathBuf};

/// On the disk when it returns.
pub fn write_whole(file: &Path, bytes: &[u8]) -> std::io::Result<()> {
    std::fs::File::create(file).and_then(|mut f| f.write_all(bytes).and_then(|()| f.sync_all()))
}

fn beside(file: &Path, end: &str) -> PathBuf {
    let mut name = file.as_os_str().to_owned();
    name.push(end);
    name.into()
}

/// The new contents or, when that fails, the old ones: never a part.
pub fn replace(file: &Path, bytes: &[u8]) -> std::io::Result<()> {
    let tmp = beside(file, ".tmp");
    let written = write_whole(&tmp, bytes).and_then(|()| std::fs::rename(&tmp, file));
    if written.is_err() {
        let _ = std::fs::remove_file(&tmp);
    }
    written
}

/// A file that could not be read goes to "name.unread", so that the next save does not write over it.
pub fn put_aside(file: &Path) -> std::io::Result<()> {
    std::fs::rename(file, beside(file, ".unread"))
}
