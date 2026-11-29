# Chromium component build: split Chromium into shared libraries
# (libmedia.so, libmedia_gpu.so, libcapture_lib.so, ...) installed next to
# chromium-bin in ${libdir}/chromium, so a single .so can be swapped.
FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

PACKAGECONFIG:append = " component-build"
# GN asserts !(is_official_build && is_component_build).
GN_ARGS:remove = "is_official_build=true"
# Non-official builds default dcheck_always_on=true; keep release behavior.
GN_ARGS:append = " is_official_build=false dcheck_always_on=false"

# Chromium 138 cannot link a component build against a prebuilt Rust stdlib
# (Yocto always uses one): undefined __rustc::__rust_alloc in lib*.so.
# Backport of Chromium main's build/rust/std/BUILD.gn fix.
SRC_URI += "file://0004-rust-link-prebuilt-stdlib-like-allocator-for-component-build.patch"

# meta-browser's 0009 makes target.json the first output of find_stdlib while
# the depfile names libstd.rlib, so ninja reruns it (and relinks ~480 .so)
# on every invocation. Keep libstd.rlib first so incremental builds work.
SRC_URI += "file://0005-rust-keep-libstd-rlib-first-output-of-find_stdlib.patch"

# Build-time tools (v8_context_snapshot_generator, ...) run under qemu with
# LD_LIBRARY_PATH=<target sysroot>/usr/lib, which wins over their $ORIGIN
# RUNPATH. The sysroot's system ICU libicuuc.so then shadows Chromium's own
# libicuuc.so (built with U_ENABLE_TRACING=1), giving
# "undefined symbol: icu_74::ResourceTracer::~ResourceTracer". Search ${B} first.
do_create_v8_qemu_wrapper[postfuncs] += "v8_qemu_wrapper_prefer_build_libs"
v8_qemu_wrapper_prefer_build_libs() {
    sed -i 's|LD_LIBRARY_PATH=|LD_LIBRARY_PATH=${B}:|' ${B}/v8-qemu-wrapper.sh
}
