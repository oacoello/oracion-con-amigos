use std::env;
use std::fs;
use std::path::PathBuf;

fn write_ordinal_res(out: &mut Vec<u8>, res_type: u16, res_id: u16, mem_flags: u16, data: &[u8]) {
    out.extend_from_slice(&(data.len() as u32).to_le_bytes()); // DataSize
    out.extend_from_slice(&32u32.to_le_bytes());               // HeaderSize
    out.extend_from_slice(&0xFFFFu16.to_le_bytes());           // Ordinal marker
    out.extend_from_slice(&res_type.to_le_bytes());            // TYPE
    out.extend_from_slice(&0xFFFFu16.to_le_bytes());           // Ordinal marker
    out.extend_from_slice(&res_id.to_le_bytes());              // NAME
    out.extend_from_slice(&0u32.to_le_bytes());                // DataVersion
    out.extend_from_slice(&mem_flags.to_le_bytes());           // MemoryFlags
    out.extend_from_slice(&0x0409u16.to_le_bytes());           // LanguageId
    out.extend_from_slice(&0u32.to_le_bytes());                // Version
    out.extend_from_slice(&0u32.to_le_bytes());                // Characteristics
    out.extend_from_slice(data);
    let pad = (4 - (data.len() % 4)) % 4;
    for _ in 0..pad {
        out.push(0);
    }
}

fn ico_to_res(ico: &[u8]) -> Vec<u8> {
    assert!(ico.len() >= 6 && ico[2] == 1 && ico[3] == 0, "Invalid ICO header");
    let count = u16::from_le_bytes([ico[4], ico[5]]) as usize;

    let mut res = Vec::new();
    // 32-byte null resource header required at start of Win32 .res file
    res.extend_from_slice(&0u32.to_le_bytes());
    res.extend_from_slice(&32u32.to_le_bytes());
    res.extend_from_slice(&[0xFF, 0xFF, 0x00, 0x00]);
    res.extend_from_slice(&[0xFF, 0xFF, 0x00, 0x00]);
    res.extend_from_slice(&[0u8; 16]);

    let mut grp_data = Vec::with_capacity(6 + count * 14);
    grp_data.extend_from_slice(&ico[0..6]);

    for i in 0..count {
        let entry_offset = 6 + i * 16;
        let entry = &ico[entry_offset..entry_offset + 16];
        let bytes_in_res =
            u32::from_le_bytes([entry[8], entry[9], entry[10], entry[11]]) as usize;
        let img_offset =
            u32::from_le_bytes([entry[12], entry[13], entry[14], entry[15]]) as usize;
        let icon_id = (i + 1) as u16;

        let img_data = &ico[img_offset..img_offset + bytes_in_res];
        write_ordinal_res(&mut res, 3, icon_id, 0x1010, img_data); // RT_ICON = 3

        grp_data.extend_from_slice(&entry[0..12]);
        grp_data.extend_from_slice(&icon_id.to_le_bytes());
    }

    write_ordinal_res(&mut res, 14, 1, 0x1030, &grp_data); // RT_GROUP_ICON = 14
    res
}

fn main() {
    println!("cargo:rerun-if-changed=assets/icon.ico");
    if env::var("CARGO_CFG_TARGET_OS").as_deref() == Ok("windows") {
        let manifest_dir = PathBuf::from(env::var("CARGO_MANIFEST_DIR").unwrap());
        let ico_path = manifest_dir.join("assets").join("icon.ico");
        let ico_bytes = fs::read(&ico_path).expect("Failed to read assets/icon.ico");
        let res_bytes = ico_to_res(&ico_bytes);

        let out_dir = PathBuf::from(env::var("OUT_DIR").unwrap());
        let res_path = out_dir.join("app_icon.res");
        fs::write(&res_path, res_bytes).expect("Failed to write app_icon.res");

        if env::var("CARGO_CFG_TARGET_ENV").as_deref() == Ok("gnu") {
            let obj_path = out_dir.join("app_icon.o");
            let status = std::process::Command::new("windres")
                .args([
                    "-i",
                    res_path.to_str().unwrap(),
                    "-o",
                    obj_path.to_str().unwrap(),
                ])
                .status()
                .expect("Failed to execute windres");
            assert!(status.success(), "windres failed to compile app_icon.res");
            println!("cargo:rustc-link-arg-bins={}", obj_path.display());
        } else {
            println!("cargo:rustc-link-arg-bins={}", res_path.display());
        }
    }
}
