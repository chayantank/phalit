//! Compiles the shipped rule set (content/yogas, content/interpretations) and the UI glossary into the library.
use std::{env, fs, path::Path};

fn main() {
    let content = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content").canonicalize().expect("content/");
    let mut out = String::from("pub static RULE_FILES: &[(&str, &str)] = &[\n");
    for kind in ["yogas", "interpretations"] {
        let dir = content.join(kind);
        println!("cargo:rerun-if-changed={}", dir.display());
        let mut files: Vec<_> = fs::read_dir(&dir)
            .unwrap()
            .map(|e| e.unwrap().path())
            .filter(|p| p.extension().is_some_and(|x| x == "yaml"))
            .collect();
        files.sort();
        for f in files {
            out += &format!("    ({kind:?}, include_str!({:?})),\n", f.display().to_string());
        }
    }
    let g = content.join("i18n/glossary.yaml");
    println!("cargo:rerun-if-changed={}", g.display());
    out += &format!("];\npub static GLOSSARY: &str = include_str!({:?});\n", g.display().to_string());
    fs::write(Path::new(&env::var("OUT_DIR").unwrap()).join("content.rs"), out).unwrap();
}
