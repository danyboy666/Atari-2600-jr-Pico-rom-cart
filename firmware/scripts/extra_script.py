import os
import shutil

Import("env")

# ---------------------------------------------------------------------------
# 1. Patch the no-OS-FatFS SD library's ffconf.h (only present when that library
#    is used; harmless otherwise).
# ---------------------------------------------------------------------------
board = env["BOARD"]
libdeps_dir = env["PROJECT_LIBDEPS_DIR"]
destdir = f'{libdeps_dir}/{board}/no-OS-FatFS-SD-SDIO-SPI-RPi-Pico/src/include'

if os.path.isdir(destdir):
    shutil.copy('patches/ffconf.h', destdir)

# ---------------------------------------------------------------------------
# 2. Disable FF_USE_TRIM in the framework's FatFS.
#
#    With FF_USE_TRIM=1, f_mkfs() calls disk_ioctl(CTRL_TRIM) for every cluster,
#    and our disk layer turns each one into a 4 KB flash erase.  Formatting a
#    3.5 MB volume therefore takes minutes, during which the firmware has not yet
#    started USB mass storage - so the drive simply does not appear and the board
#    looks dead.  With TRIM off, formatting only writes the boot sector, the FAT
#    and the root directory: milliseconds, and the drive is available right after
#    boot.  Old data left behind is unreferenced by the fresh filesystem.
#
#    The patch is idempotent and only touches this single define.
# ---------------------------------------------------------------------------
def patch_use_trim():
    try:
        framework = env.PioPlatform().get_package_dir("framework-arduinopico")
    except Exception:
        return
    if not framework:
        return

    ffconf = os.path.join(framework, "libraries", "FatFS", "src", "ffconf.h")
    if not os.path.isfile(ffconf):
        return

    with open(ffconf, "r", encoding="utf-8", errors="replace") as fh:
        text = fh.read()

    new_text = text
    for value in ("1", "0"):
        needle = "#define FF_USE_TRIM\t\t%d" % (1 if value == "1" else 0)
        if needle in new_text and value == "1":
            new_text = new_text.replace(needle, "#define FF_USE_TRIM\t\t0")

    # fallback: whitespace-insensitive replace of the first FF_USE_TRIM define
    if "FF_USE_TRIM" in new_text and "#define FF_USE_TRIM\t\t0" not in new_text:
        import re
        new_text = re.sub(r"(?m)^#define\s+FF_USE_TRIM\s+1\s*$",
                          "#define FF_USE_TRIM\t\t0", new_text)

    if new_text != text:
        try:
            with open(ffconf, "w", encoding="utf-8") as fh:
                fh.write(new_text)
            print("FatFS: patched FF_USE_TRIM -> 0 (fast first-boot format)")
        except OSError as exc:
            print("FatFS: could not patch ffconf.h: %s" % exc)

patch_use_trim()
