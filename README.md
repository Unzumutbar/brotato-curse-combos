# Curse Combos (Brotato mod)

Brotato keeps its three item modifiers apart: a cursed item can't be mutated or turned Mecha, and a
mutated or Mecha item can't be cursed. This mod lets them stack:

| Combination | Applies to | Default |
|---|---|---|
| Cursed + Mutated | items (mutation only ever targets items) | on |
| Cursed + Mecha | weapons (only weapons can become Mecha) | on |
| Cursed + Mecha + Mutated | weapons: mutation may also pick cursed Mecha weapons | off |
| Shop rolls Cursed Mecha weapons | the shop can offer such weapons directly | off |

Requires the **Abyssal Terrors** (curse) and **Primal Dread** (mutation, Mecha) DLCs.
Languages: English, Deutsch, 简体中文, 繁體中文, 日本語.

## What it changes

- **Which modifiers can stack:** `ItemService.can_item_be_cursed`, `can_item_be_mutated` and
  `can_weapon_be_mechanized`, each controlled by its own switch.
- **Combining weapons:** vanilla upgrades a combined weapon by one modifier only (curse wins), which would drop
  meca power, parts and modules. Combos get the curse upgrade and then the meca upgrade on top. Weapons can
  combine when one is plain, when one's modifiers are a subset of the other's, or when the result is a
  combination that is switched on: a cursed weapon and a Mecha weapon combine into a cursed Mecha weapon. So
  with full weapon slots the shop lets you buy a Mecha copy of a cursed weapon you own (and the other way
  round) and combines it right away.
- **Mechanizing a cursed weapon:** vanilla rebuilds the stats from the plain base weapon, which would lose
  the curse bonus. The curse is applied again on top, using the weapon's curse strength.
- **Cursing a Mecha weapon:** the meca parts counter (refunded when you dismantle) and the +1 Evolution
  marker are not boosted by the curse.
- **Better-tier mutation** of a cursed item: the new item is cursed too, at least as strongly.
- **Mutating a weapon** (triple switch): the weapon keeps its slot. As with items, the mutation removes a
  negative effect if there is one, otherwise it copies an effect into the Tumor. The weapon is marked
  mutated either way.
- **Inventory:** gear with several modifiers shows one frame per modifier, one inside the other.

Changes apply to new curses, mutations and upgrades; existing gear keeps what it has. Saves store each
modifier separately, so combos survive save and continue.

## Settings

With [ModOptions](https://steamcommunity.com/sharedfiles/filedetails/?id=3598984651) installed:
**Options → Mods → Curse Combos**. Without it, the defaults above apply.

## Install

- **Steam:** subscribe on the [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3851379627).
  The Steam mod loader only reads subscribed Workshop items and ignores the `mods` folder.
- **GOG / Epic / non-Steam:** download `Local-CurseCombos.zip` from the
  [latest release](https://github.com/Unzumutbar/brotato-curse-combos/releases/latest) (or build it with
  `python build.py`) and put it into the `mods` folder next to `Brotato.exe`.

`workshop/upload.gd` publishes the Workshop item: build into `workshop/content/` with
`python build.py workshop/content/Local-CurseCombos.zip`, then run from the game folder with `SteamAppId=1942280`:
`GodotWorkshopUtility.exe --no-window -s <repo>/workshop/upload.gd` (logs to `workshop/upload.log`).

`modloader.log` (in `%APPDATA%\Brotato\logs`) shows `Local-CurseCombos: All hooks active` when everything is
hooked in.

## Translations

`mods-unpacked/Local-CurseCombos/translations/curse_combos.csv` is loaded at startup: first column is the
key, the header row names the locales (Brotato uses `en`, `de`, `zh`, `zh_TW`, `ja`, `ko`, `fr`, `ru`, `pl`,
`es`, `pt`, `tr`, `it`). Add a column to add a language.

## Compatibility

Tested with Brotato 1.2.0.6 and mod loader 6.3.0. Works next to mods that extend the same scripts, since
every hook calls the original. It replaces the vanilla logic in only two places: weapon combining when a
combo is involved, and the shop roll when the shop switch is on.

## License

MIT
