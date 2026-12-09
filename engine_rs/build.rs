// Compiles the vendored Swiss Ephemeris 2.10.03 C library (same file list as its Makefile's SWEOBJ).
fn main() {
    let dir = "vendor/swisseph";
    let files = ["swedate", "swehouse", "swejpl", "swemmoon", "swemplan", "sweph", "swephlib", "swecl", "swehel"];
    cc::Build::new()
        .files(files.iter().map(|f| format!("{dir}/{f}.c")))
        .include(dir)
        // one global Swiss Ephemeris state on every platform: by default Linux/Android (__thread) and MSVC
        // (__declspec(thread)) keep it per thread, so the ephemeris path set on one thread is missing on every other
        // (the app calls from a thread pool). Calls are serialised by lib.rs swe_lock.
        .define("TLSOFF", None)
        .warnings(false)
        .compile("swe");
    println!("cargo:rerun-if-changed={dir}");
}
