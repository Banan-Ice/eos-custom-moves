# BurnHpPoisonRotationEU — v0.9.2 (Pokémon Mystery Dungeon Explorers of Sky EU)

**One self-contained display patch** replacing the tested BurnHpRotationEU v0.8.
Uses two hooks in overlay29 and code in ExtraSpace overlay36.
Do not apply v0.8 after v0.9.

## Display

- HP: native rotation plus 60 frames of green current HP after final head status; always green with no head statuses.
- Burn (`monster+0xBF == 1`): native red flame icon mask `0x02`, red number for stacks 2..10.
- Poison (`monster+0xBF == 2`): native white skull icon mask `0x04`, number for stacks 2..10.
- Badly Poisoned (`monster+0xBF == 3`): native purple skull icon mask `0x08`, number for stacks 2..10.
- Native status icon rotation is unchanged, and the number appears only when its matching native icon is selected.
- The dynamic X/Y anchor and Y=-16 adjustment are unchanged from v0.8/v0.7.
- Burn and Poison share `monster+0x0B` but have separate high-nibble markers:
  - Burn = `0xA0 | count` (existing InflictBurnCustom unchanged)
  - Poison and Toxic = `0xB0 | count` (new convention)
- Both cap at 10. Only counters explicitly initialized by custom attack functions are shown.
- The display hook is **read-only**: it never changes `monster+0x0B`. Initialization, stacking, cure and reset must be performed by the custom status routines. A native cure outside those routines leaves the byte untouched; the marker + native status checks prevent display while it is cured, but a future reapplication should explicitly initialize the counter.

## Poison color: not yet experimentally identified

`NUMBER_COLOR_UNK_0x4` (value **4**) is the current **candidate**, not a confirmed violet.
The numeric palette enum documents red, green, yellow, dark green and light blue, but not violet. Test the appearance in-game; change `PoisonNumberColorEU` in `asm_patches/header_stub_eu.asm` and reassemble to try another palette value (0..11). If no suitable native palette exists, custom palette or texture is needed.

## Applying poison stacks

This SkyPatch **displays**, but does not inflict poison or magically add stacks. A separate minimal, dependency-free `AddPoisonStacks.asm` is included in the sources ZIP:

```
; After native Poison/Toxic application succeeds:
; r0 = target entity*
; r1 = number of stacks to add
; r2 = whether the target was poisoned BEFORE this attack
;      0 new poison / 1 existing poison
bl AddPoisonStacks
```

Call only on successfully accepted applications. For already-poisoned targets, your custom attack will need to decide how to validate another application; do not bypass native immunity checks without review. If the target was newly poisoned, set r2=0 so an old `0xB0` marker is discarded. `AddPoisonStacks` does **not** inflict a native status, trigger Synchronize, set timers or show messages. Its returned r0 is the new stack total, or 0 for invalid input.

## Installing

1. Back up your EU ROM. ExtraSpace is required (automatic patch dependency).
2. Install `BurnHpPoisonRotationEU.skypatch`; no older Burn or HP display patch is needed.
3. You can apply it over v0.8: v0.9 reuses the same overlay29 hook locations and overwrites the same reserved overlay36 range. Its second hook target is moved from `0x023D81B0` to `0x023D81E0`.
4. On an existing SkyTemple project, keep the same patch ID `BurnHpRotationEU` so it represents an upgrade rather than a separate patch.

## Technical details

- `DisplayMonster` hook at `0x02304DE4`, handler `0x023D7FF0`
- `AnimateAndDisplayStatusIcons` head-icon hook at `0x022DE348`, handler `0x023D81E0`
- 22-pointer monster cache `0x023D8390` (ends at `0x023D83E7`)
- overlay36 range reserved for this patch: `0x023D7FF0..0x023D83EF`
- Patch magic at hook+4: `BIPA` (`0x41504942`)

ARMv5 syntax and section sizes were checked using clang; **no SkyTemple ARMIPS import or emulator test was run**. Always test on a backup. Purple palette is still uncertain.

## v0.9.1 — Fix ARMIPS (SkyTemple 1.8.4)

Corrected `patch_ov36.asm` line 72: ARMIPS rejected `strbeq` (`Invalid ARM opcode`).
Use an ordinary conditional branch and a plain `strb` instead. Removed an unused
register move to keep the first hook at precisely 0x1F0 bytes (the available
ExtraSpace section size). No change to HP rotation, rendering position, color,
or markers. The internal SkyTemple patch ID remains `BurnHpRotationEU` so this
replaces the previous version, not a second conflicting patch.

If SkyTemple displays "ROM may be corrupted" after an unsuccessful patch,
restore the ROM from a pre-error backup before trying again.

The corrected ARM section was syntax-checked using clang for ARMv5TE and its
actual section size measured. This does **not** substitute for running ARMIPS
inside SkyTemple or an emulator test.

## v0.9.2 — Display no longer modifies stacks

Removed the `monster+0x0B` reset from `BurnAndHpCacheHook`.
Only the custom status application / removal functions may modify that field.
The patch still checks both the native status and the `0xA0` / `0xB0` marker
before displaying the badge. No changes to the HP rotation, colors,
positioning, or native icon processing.

The patch still uses the **same internal patch ID** `BurnHpRotationEU`
and can be applied on top of v0.9.1 or on a ROM with ExtraSpace.
