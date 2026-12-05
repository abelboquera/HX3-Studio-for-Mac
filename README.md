# HX3 Studio for Mac

A free, open-source native macOS editor for **KeyboardPartner HX3.5** organ engines (built in SwiftUI + CoreMIDI, Universal 2 for Apple Silicon & Intel).

Designed by an organist for organists: instead of digging through hundreds of numbered parameter rows in a Windows virtual machine, HX3 Studio organizes the everyday tonewheel, Leslie, reverb, EQ, split, MIDI, and hardware controls into a clean native Mac interface that talks directly to your HX3.5 over USB-MIDI SysEx.

## Download

Download the signed and Apple-notarized macOS installer from the [Releases](https://github.com/abelboquera/HX3-Studio-for-Mac/releases) page:

- **`HX3_Studio_v1.0.0.dmg`** — Universal 2 (Apple Silicon & Intel), macOS 13.0 (Ventura) or later.
- Open the `.dmg` and drag **HX3 Studio** into your **Applications** folder.

## Features

- **Native USB-MIDI SysEx (CoreMIDI)**: Auto-detects `HX3_USB` on plug-in (or lets you select any DIN MIDI interface manually). Fast batch reads (~200 ms full sync) with zero drivers and without locking your organ out of normal MIDI CC transmission.
- **Console & Drawbars**: Interactive Upper, Lower, and Pedal drawbars with classic registration shortcuts, Percussion rocker switches, Vibrato/Chorus V1–C3 selector, Leslie Run/Fast/Bypass, Split, Reverb, and Master/Drive/Tone/Output Trim strip.
- **Organ & Tonewheel**: Organ Model, Cap Set / Tapering (1955 / 1961 / 1972 / Recapped), Wave Set, Leakage, Flutter, Tuning (433–447 Hz), Key Click (Flex/Damping), High Trigger, Foldback, Percussion calibration, Scanner Vibrato voicing (with live A/B presets), and AO-28 preamp / manual balances.
- **Rotary & Amp**: Leslie 122 / 147 / 760 cabinet models, Tube Drive and Push/Pull power tube character, Horn and Bass Rotor slow/fast speeds and ramp inertia, Crossover, Stereo Spread, Throb, Near/Room reflections, and Horn FIR filter.
- **Effects & EQ**: Reverb program switching and SAM5504 DSP voicing (supports both standard `0123` and `noGM` `1123` DSP reverbs: Short/Large Hall, Short/Vocal Plate) plus a 3-band parametric Master EQ with live curve preview.
- **Split & MIDI**: Interactive 61-key visual split keyboard (click any key C1–C6 to set the split point), split routing modes, software override option for faulty physical split switches (`#5147`), semitone transpose, MIDI channel / CC Set / Local Keyboard Enables, and a live incoming MIDI Monitor.
- **Hardware, Presets & Safe Backups**:
  - **Live RAM auditioning**: All edits audition immediately in RAM without wearing EEPROM; revert anytime.
  - **1-click Full JSON Backup & Restore** before making changes.
  - **Safe Sound-Only `.ini` Importer**: Load HX3 Manager `.ini` sound snapshots (such as the B3 Match Project `.ini`) into RAM or permanently **without** overwriting your own physical drawbars, pots, switch remaps, System Inits, MIDI CC Set, or Split.
  - **Panel16 Switches & Front-Panel Pots**: Assign switch functions, toggle Latching vs Momentary mode, adjust ADC Hysteresis/Scaling, recall/save Common Presets, and inspect any parameter by `#number`.

## Compatibility & Safety Notes

- **Tested on**: **HX3.5 firmware `5.840`** (FPGA `12032026`) over USB-MIDI (`HX3_USB`).
- **Not tested on**: HX3.4, HX3.6, or HX3.7. Parameter numbers and SysEx behavior differ on older/newer generations.
- **No firmware flashing**: HX3 Studio intentionally does **not** flash MCU firmware, FPGA bitstreams, or DSP `.dfu` files. Keep using official KeyboardPartner tools (`HX3 Manager` / `DreamDFU`) for firmware updates.
- **Always back up first**: Use **Save to Organ -> Export Full JSON Backup...** before saving permanent changes to EEPROM/DataFlash.

## Building from Source

Requires macOS 13+ and Swift 5.9+ (Xcode Command Line Tools):

```bash
# Quick local build (current architecture)
./build_app.sh

# Universal 2 signed & notarized DMG (set your own Apple signing identity & notarytool profile)
APPLE_SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" \
HX3_NOTARY_PROFILE="your-notary-profile" \
./build_release_dmg.sh
```

## Disclaimer

This is an unofficial, independent, open-source community project by Abel Boquera and is **not** affiliated with, sponsored by, or endorsed by KeyboardPartner GmbH. HX3 and KeyboardPartner are trademarks of their respective owners. SysEx command structure is based on KeyboardPartner's publicly documented HX3.5 firmware protocol.

## License

MIT License — see [LICENSE](LICENSE).
