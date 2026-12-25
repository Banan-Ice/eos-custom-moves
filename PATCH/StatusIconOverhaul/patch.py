"""EoS EU: native head-status icon rotation + green current HP + burn / poison stacks."""
from typing import Callable
from ndspy.rom import NintendoDSRom
from skytemple_files.common.ppmdu_config.data import Pmd2Data, GAME_VERSION_EOS, GAME_REGION_EU
from skytemple_files.common.util import read_u32, get_binary_from_rom
from skytemple_files.patch.handler.abstract import AbstractPatchHandler, DependantPatch

OV29_START_EU = 0x022DCB80
BURN_HOOK_ADDR = 0x02304DE4
HP_HOOK_ADDR = 0x022DE348
BURN_HOOK_TARGET = 0x023D7FF0
HP_HOOK_TARGET = 0x023D81E0
ORIGINAL_BURN = 0xE1A00007       # mov r0,r7
ORIGINAL_HP = 0xEBFFFB84         # bl DisplayStatusIcon at 0x022DD160
OV36_HOOK_OFFSET = 0x30F70
MAGIC = 0x41504942              # BIPA (v0.9.2)
KNOWN_OLD_MAGICS = (0x32444942, 0x33504942, 0x34504942,
                    0x35504942, 0x36504942, 0x37504942, 0x38504942, 0x39504942, MAGIC)


def branch_word(site: int, target: int) -> int:
    delta = target - (site + 8)
    if delta % 4 or not (-0x2000000 <= delta < 0x2000000):
        raise ValueError(f"Invalid ARM BL branch at 0x{site:X}")
    return 0xEB000000 | ((delta // 4) & 0xFFFFFF)


BURN_BRANCH = branch_word(BURN_HOOK_ADDR, BURN_HOOK_TARGET)
HP_BRANCH = branch_word(HP_HOOK_ADDR, HP_HOOK_TARGET)
HP_OLD_BRANCH = branch_word(HP_HOOK_ADDR, 0x023D81B0)  # v0.8 target


def _get_ov29_word(rom, config, address: int) -> int:
    ov29 = get_binary_from_rom(rom, config.bin_sections.overlay29)
    return read_u32(ov29, address - OV29_START_EU)


class PatchHandler(AbstractPatchHandler, DependantPatch):
    @property
    def name(self) -> str:
        return "BurnHpRotationEU"

    @property
    def description(self) -> str:
        return ("EoS EU: inserts current green HP (60 frames) after the last head "
                "status icon. Shows HP continuously with no head statuses. "
                "Retains burn stack badge, adds poison and toxic stack badge, "
                "and native sprite tracking. Never resets stacks from display. Replaces BurnHpRotationEU v0.8; "
                "requires ExtraSpace.")

    @property
    def author(self) -> str:
        return "Custom EoS"

    @property
    def version(self) -> str:
        return "0.9.2-burn-poison-hp-rotation-no-auto-reset"

    def depends_on(self) -> list[str]:
        return ["ExtraSpace"]

    def is_applied(self, rom: NintendoDSRom, config: Pmd2Data) -> bool:
        if config.game_version != GAME_VERSION_EOS or config.game_region != GAME_REGION_EU:
            return False
        if _get_ov29_word(rom, config, BURN_HOOK_ADDR) != BURN_BRANCH:
            return False
        if _get_ov29_word(rom, config, HP_HOOK_ADDR) != HP_BRANCH:
            return False
        try:
            ov36 = get_binary_from_rom(rom, config.bin_sections.overlay36)
            return read_u32(ov36, OV36_HOOK_OFFSET + 4) == MAGIC
        except (AttributeError, IndexError, ValueError):
            return False

    def apply(self, apply: Callable[[], None], rom: NintendoDSRom, config: Pmd2Data) -> None:
        if config.game_version != GAME_VERSION_EOS or config.game_region != GAME_REGION_EU:
            raise NotImplementedError("Only EoS EU is supported")
        old_burn = _get_ov29_word(rom, config, BURN_HOOK_ADDR)
        old_hp = _get_ov29_word(rom, config, HP_HOOK_ADDR)
        if old_burn not in (ORIGINAL_BURN, BURN_BRANCH):
            raise ValueError(f"Unknown code at burn hook 0x{BURN_HOOK_ADDR:08X}: 0x{old_burn:08X}")
        if old_hp not in (ORIGINAL_HP, HP_OLD_BRANCH, HP_BRANCH):
            raise ValueError(f"Unknown code at HP hook 0x{HP_HOOK_ADDR:08X}: 0x{old_hp:08X}")
        if old_burn == BURN_BRANCH:
            ov36 = get_binary_from_rom(rom, config.bin_sections.overlay36)
            first = read_u32(ov36, OV36_HOOK_OFFSET)
            marker = read_u32(ov36, OV36_HOOK_OFFSET + 4)
            if not ((first == 0xEA000000 and marker in KNOWN_OLD_MAGICS)
                    or first == 0xE92D41F0):
                raise ValueError("An unknown patch owns the burn hook. Refusing to overwrite.")
        apply()

    def unapply(self, unapply: Callable[[], None], rom: NintendoDSRom, config: Pmd2Data) -> None:
        raise NotImplementedError("Restore using a ROM/project backup")
