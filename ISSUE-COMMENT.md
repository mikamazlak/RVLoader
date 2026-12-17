Hi! I investigated this issue by disassembling the v2.1 `bt.bin` module, and I can confirm exactly why Classic mode never works — it's a bug in the closed-source module, not user configuration.

**Evidence (Thumb big-endian disassembly of `bt.bin`, SHA-256 `1e8c7327…`):**

1. **Wrong extension ID.** `SetExtension` (VA `0x138b1fc4`) handles ext=1 (Nunchuk) correctly, writing `00 00 A4 20 00 00`. For ext=2 (Classic) it writes the constant `0xA4201010` and then overwrites the first byte with `01`, resulting in `00 00 01 20 10 10` instead of the valid Classic ID `00 00 A4 20 01 01`. No game recognizes this extension.
2. **Classic report data is never generated.** The extension report builder (`0x138b2180`) only handles ext=0 (zeroes 6 bytes) and ext=1 (Nunchuk). For ext=2 it returns without writing anything.
3. **CC mapping fields are never read.** A scan of all accesses to the global config shows reads only from the WM (0x20–0x58) and NU (0x5C–0x6C) mapping fields — zero accesses to the CC fields (0x74–0xB4), including modifiers/negModifiers. The frontend (`gc2wiimote.lua`, identical in v2.1 and current main) writes the full 488-byte mapping correctly; it's simply ignored for Classic.

This matches the report here: complete CC mapping, no buttons work, in every game — while Wiimote and Wiimote+Nunchuk modes work fine.

**Fix:** I wrote a binary patch that (1) corrects the Classic ID literal, (2) hooks the report builder, and (3) adds a code cave that generates the 6-byte Classic report (format 0x01) from the CC mapping fields. It was validated in Unicorn emulation and **confirmed working on real hardware** (standard Wii, RVLoader v2.1, COD with a GameCube controller in Classic mode). Happy to share the patch script and full technical report if useful for an official fix in the source.

Thanks for the great loader — GC2Wiimote with a working Classic mode would be amazing!
