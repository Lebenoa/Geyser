# Generates the two resources DialogButton uses to map Java atlas sprites to
# Bedrock vanilla textures:
#   assets/geyser/bedrock/valid-textures.txt  - every file path the vanilla Bedrock
#       resource pack provides under textures/items and textures/blocks (suffix only).
#   assets/geyser/bedrock/java-name-map.txt   - java sprite -> bedrock suffix for
#       every name that differs between editions ("item/white_dye=items/dye_powder_white").
#
# Inputs (downloaded by hand):
#   item_texture.json + terrain_texture.json  from Mojang/bedrock-samples
#       (resource_pack/textures/*_texture.json)
#   java-textures.txt                         lines "assets/minecraft/textures/{block,item}/x.png"
#       listed out of the matching Java client jar (zip listing of assets).
#
# Every mapping target is verified against the valid set, so the generated data can
# never point at a texture the Bedrock client does not have (no checkerboard icons).

$ErrorActionPreference = "Stop"
$work = "$env:TEMP\bedrock-textures"
$fork = Split-Path -Parent $PSScriptRoot
$res  = "$fork\core\src\main\resources\assets\geyser\bedrock"
New-Item -ItemType Directory -Force -Path $res | Out-Null

# --- valid Bedrock texture set -------------------------------------------------

$valid = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
foreach ($file in @("item_texture.json", "terrain_texture.json")) {
    # Scan the raw JSON instead of parsing it: texture entries come as strings, arrays,
    # objects with "path", and arrays of tinted objects - the regex catches every shape.
    $raw = Get-Content "$work\$file" -Raw
    foreach ($m in [regex]::Matches($raw, '"(textures/(?:items|blocks)/[^"\r\n]+)"')) {
        $path = $m.Groups[1].Value
        if ($path -notmatch '^textures/(items|blocks)/[^/]+(/[^/]+)*$') { continue }
        [void]$valid.Add($path.Substring("textures/".Length))
    }
}
# Files that exist in the vanilla resource pack but are not aliased in either texture
# json (verified by fetching the raw file): the pre-colored carried grass side, slime
# and honey block textures.
[void]$valid.Add("blocks/grass_side_carried")
[void]$valid.Add("blocks/slime")
[void]$valid.Add("blocks/honey_side")
[void]$valid.Add("blocks/dispenser_front_horizontal")
[void]$valid.Add("blocks/dropper_front_horizontal")
# Java textures shipped in the Forcetus Bedrock pack (monorepo resourcespack/bedrock,
# textures/items/forcetus/<name>.png): vanilla Bedrock has no file for these at all, so
# the pack provides the icon instead.
foreach ($injected in @("bone_meal", "ink_sac", "glow_ink_sac", "turtle_scute", "azure_bluet",
        "dark_oak_leaves", "dark_oak_sapling", "podzol_top", "quartz_pillar_top", "smooth_stone",
        "tripwire_hook", "twisting_vines", "weeping_vines", "big_dripleaf_side")) {
    [void]$valid.Add("items/forcetus/$injected")
}
"bedrock valid paths: $($valid.Count)"
[System.IO.File]::WriteAllText("$res\valid-textures.txt", (($valid | Sort-Object) -join "`n") + "`n")

# --- java texture names --------------------------------------------------------

$java = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
foreach ($line in [System.IO.File]::ReadLines("$work\java-textures.txt")) {
    if ($line -match '^assets/minecraft/textures/(block|item)/(.+)\.png$') {
        [void]$java.Add("$($Matches[1])/$($Matches[2])")
    }
}
"java sprites: $($java.Count)"

# --- rename rules --------------------------------------------------------------

# Java names whose Bedrock file is unrelated by any pattern. All verified against
# the valid set before being recorded.
$explicit = @{
    "item/bucket"               = "items/bucket_empty"
    "item/map"                  = "items/map_empty"
    "item/filled_map"           = "items/map_filled"
    "item/oak_door"             = "items/door_wood"
    "item/oak_sign"             = "items/sign"
    "item/oak_hanging_sign"     = "items/hanging_sign"
    "item/cod"                  = "items/fish_raw"
    "item/salmon"               = "items/fish_salmon_raw"
    "item/tropical_fish"        = "items/fish_clownfish_raw"
    "item/pufferfish"           = "items/fish_pufferfish_raw"
    "item/cooked_cod"           = "items/fish_cooked"
    "item/cooked_salmon"        = "items/fish_salmon_cooked"
    "item/beef"                 = "items/beef_raw"
    "item/porkchop"             = "items/porkchop_raw"
    "item/mutton"               = "items/mutton_raw"
    "item/chicken"              = "items/chicken_raw"
    "item/rabbit"               = "items/rabbit_raw"
    "item/melon_slice"          = "items/melon"
    "item/sugar_cane"           = "items/reeds"
    "item/nautilus_shell"       = "items/nautilus"
    "item/heart_of_the_sea"     = "items/heartofthesea_closed"
    "item/dragon_breath"        = "items/dragons_breath"
    "item/enchanted_book"       = "items/book_enchanted"
    "item/book"                 = "items/book_normal"
    "item/writable_book"        = "items/book_writable"
    "item/written_book"         = "items/book_written"
    "item/dark_oak_boat"        = "items/boat_darkoak"
    "item/minecart"             = "items/minecart_normal"
    "item/lapis_lazuli"         = "items/dye_powder_blue"
    "item/bow"                  = "items/bow_standby"
    "item/potion"               = "items/potion_bottle_drinkable"
    "item/splash_potion"        = "items/potion_bottle_splash"
    "item/lingering_potion"     = "items/potion_bottle_lingering"
    "item/glass_bottle"         = "items/potion_bottle_empty"
    "item/redstone"             = "items/redstone_dust"
    "item/slime_ball"           = "items/slimeball"
    "item/nether_brick"         = "items/netherbrick"
    "item/popped_chorus_fruit"  = "items/chorus_fruit_popped"
    "item/totem_of_undying"     = "items/totem"
    "item/barrier"              = "blocks/barrier"
    "item/music_disc_13"        = "items/record_13"
    "item/music_disc_cat"       = "items/record_cat"
    "item/music_disc_blocks"    = "items/record_blocks"
    "item/music_disc_chirp"     = "items/record_chirp"
    "item/music_disc_far"       = "items/record_far"
    "item/music_disc_mall"      = "items/record_mall"
    "item/music_disc_mellohi"   = "items/record_mellohi"
    "item/music_disc_stal"      = "items/record_stal"
    "item/music_disc_strad"     = "items/record_strad"
    "item/music_disc_ward"      = "items/record_ward"
    "item/music_disc_wait"      = "items/record_wait"
    "item/music_disc_11"        = "items/record_11"
    "item/music_disc_pigstep"   = "items/record_pigstep"
    "item/woodland_mansion_map" = "items/map_mansion"
    "item/ocean_monument_map"   = "items/map_monument"
    "item/plains_village_map"   = "items/map_plains_village"
    "item/savanna_village_map"  = "items/map_savanna_village"
    "item/snowy_village_map"    = "items/map_snowy_village"
    "item/taiga_village_map"    = "items/map_taiga_village"
    "item/swamp_hut_map"        = "items/map_swamp_hut"
    "item/jungle_pyramid_map"   = "items/map_jungle_temple"
    "item/warm_ocean_ruins_map" = "items/map_warm_ocean_ruins"
    "item/buried_treasure_map"  = "items/map_buried_treasure"
    "item/abandoned_camp_map"   = "items/map_abandoned_campsite"
    "item/buried_mineshaft_map" = "items/map_mineshaft"
    "item/desert_pyramid_map"   = "items/map_desert_pyramid"
    "item/desert_village_map"   = "items/map_desert_village"
    "item/buried_ancient_city_map" = "items/map_ancient_city"
    "item/dark_oak_sign"        = "items/sign_darkoak"
    "item/elytra_broken"        = "items/broken_elytra"
    "item/fishing_rod"          = "items/fishing_rod_uncast"
    "item/fire_charge"          = "items/fireball"
    "item/firework_rocket"      = "items/fireworks"
    "item/firework_star"        = "items/fireworks_charge"
    "item/glistering_melon_slice" = "items/melon_speckled"
    "item/fermented_spider_eye" = "items/spider_eye_fermented"
    "item/golden_spear"         = "items/spear/gold_spear"
    "item/wooden_spear"         = "items/spear/wood_spear"
    "item/golden_nautilus_armor" = "items/nautilus_armor/gold_nautilus_armor"
    "item/tropical_fish_bucket" = "items/bucket_tropical"
    "item/tropical_fish_spawn_egg" = "items/spawn_eggs/spawn_egg_tropicalfish"
    "item/candle"               = "items/candles/candle"
    "block/bricks"              = "blocks/brick"
    "block/poppy"               = "blocks/flower_rose"
    "block/grass_block_side"    = "blocks/grass_side_carried"
    "block/nether_bricks"       = "blocks/nether_brick"
    "block/red_nether_bricks"   = "blocks/red_nether_brick"
    "block/end_stone_bricks"    = "blocks/end_bricks"
    "block/andesite"            = "blocks/stone_andesite"
    "block/granite"             = "blocks/stone_granite"
    "block/diorite"             = "blocks/stone_diorite"
    "block/polished_basalt"     = "blocks/polished_basalt_side"
    "block/stone_bricks"        = "blocks/stonebrick"
    "block/mossy_stone_bricks"  = "blocks/stonebrick_mossy"
    "block/cracked_stone_bricks" = "blocks/stonebrick_cracked"
    "block/sandstone"           = "blocks/sandstone_normal"
    "block/cut_sandstone"       = "blocks/sandstone_smooth"
    "block/red_sandstone"       = "blocks/red_sandstone_normal"
    "block/packed_ice"          = "blocks/ice_packed"
    "block/mossy_cobblestone"   = "blocks/cobblestone_mossy"
    "block/terracotta"          = "blocks/hardened_clay"
    "block/rooted_dirt"         = "blocks/dirt_with_roots"
    "block/short_grass"         = "blocks/tallgrass"
    "block/sugar_cane"          = "blocks/reeds"
    "block/lily_pad"            = "blocks/waterlily"
    "block/kelp"                = "items/kelp"
    "block/item_frame"          = "items/item_frame"
    "block/comparator"          = "items/comparator"
    "block/repeater"            = "items/repeater"
    "block/prismarine"          = "blocks/prismarine_rough"
    "block/dark_prismarine"     = "blocks/prismarine_dark"
    "block/torch"               = "blocks/torch_on"
    "block/redstone_torch"      = "blocks/redstone_torch_off"
    "block/redstone_lamp"       = "blocks/redstone_lamp_off"
    "block/rail"                = "blocks/rail_normal"
    "block/powered_rail"        = "blocks/rail_golden"
    "block/detector_rail"       = "blocks/rail_detector"
    "block/activator_rail"      = "blocks/rail_activator"
    "block/dark_oak_log"        = "blocks/log_big_oak"
    "block/mangrove_log"        = "blocks/mangrove_log_side"
    "block/cherry_log"          = "blocks/cherry_log_side"
    "block/pale_oak_log"        = "blocks/pale_oak_log_side"
    "block/poplar_log"          = "blocks/poplar_log_side"
    "block/crimson_planks"      = "blocks/huge_fungus/crimson_planks"
    "block/warped_planks"       = "blocks/huge_fungus/warped_planks"
    "block/crimson_stem"        = "blocks/huge_fungus/crimson_log_side"
    "block/warped_stem"         = "blocks/huge_fungus/warped_stem_side"
    "block/crimson_nylium"      = "blocks/crimson_nylium_side"
    "block/warped_nylium"       = "blocks/warped_nylium_side"
    "block/cobweb"              = "blocks/web"
    "block/note_block"          = "blocks/noteblock"
    "item/cocoa_beans"          = "blocks/cocoa_stage_2"
    # The legacy dye_powder_* files double as material piles: dye_powder_white IS bone meal,
    # _black is ink sac, _brown is cocoa, _blue is lapis. The modern dye pouches are the _new
    # variants (added for white/black/brown/blue only).
    "item/white_dye"            = "items/dye_powder_white_new"
    "item/black_dye"            = "items/dye_powder_black_new"
    "item/brown_dye"            = "items/dye_powder_brown_new"
    "item/blue_dye"             = "items/dye_powder_blue_new"
    "item/bone_meal"            = "items/forcetus/bone_meal"
    "item/ink_sac"              = "items/forcetus/ink_sac"
    "item/glow_ink_sac"         = "items/forcetus/glow_ink_sac"
    "item/turtle_scute"         = "items/forcetus/turtle_scute"
    "block/azure_bluet"         = "items/forcetus/azure_bluet"
    "block/dark_oak_leaves"     = "items/forcetus/dark_oak_leaves"
    "block/dark_oak_sapling"    = "items/forcetus/dark_oak_sapling"
    "block/podzol_top"          = "items/forcetus/podzol_top"
    "block/quartz_pillar_top"   = "items/forcetus/quartz_pillar_top"
    "block/smooth_stone"        = "items/forcetus/smooth_stone"
    "block/tripwire_hook"       = "items/forcetus/tripwire_hook"
    "block/twisting_vines"      = "items/forcetus/twisting_vines"
    "block/weeping_vines"       = "items/forcetus/weeping_vines"
    "block/big_dripleaf_side"   = "items/forcetus/big_dripleaf_side"
    "block/flowering_azalea_side" = "blocks/azalea_leaves_flowers"
    "block/deepslate"           = "blocks/deepslate/deepslate"
    "block/cobbled_deepslate"   = "blocks/deepslate/cobbled_deepslate"
    "block/deepslate_bricks"    = "blocks/deepslate/deepslate_bricks"
    "block/deepslate_tiles"     = "blocks/deepslate/deepslate_tiles"
    "block/polished_deepslate"  = "blocks/deepslate/polished_deepslate"
    "block/chiseled_deepslate"  = "blocks/deepslate/chiseled_deepslate"
    "block/dandelion"           = "blocks/flower_dandelion"
    "block/allium"              = "blocks/flower_allium"
    "block/blue_orchid"         = "blocks/flower_blue_orchid"
    "block/cornflower"          = "blocks/flower_cornflower"
    "block/lily_of_the_valley"  = "blocks/flower_lily_of_the_valley"
    "block/oxeye_daisy"         = "blocks/flower_oxeye_daisy"
    "block/dark_oak_planks"     = "blocks/planks_big_oak"
    "block/slime_block"         = "blocks/slime"
    "block/honey_block_side"    = "blocks/honey_side"
    "block/flowering_azalea_leaves" = "blocks/azalea_leaves_flowers"
    "block/brown_mushroom"      = "blocks/mushroom_brown"
    "block/red_mushroom"        = "blocks/mushroom_red"
    "block/lilac_top"           = "blocks/double_plant_syringa_top"
    "block/sunflower_front"     = "blocks/double_plant_sunflower_top"
    "block/dispenser_front"     = "blocks/dispenser_front_horizontal"
    "block/dropper_front"       = "blocks/dropper_front_horizontal"
    "item/clock_16"             = "items/clock_item"
    "item/compass_00"           = "items/compass_item"
    "block/peony_top"           = "blocks/double_plant_paeonia_top"
    "block/rose_bush_top"       = "blocks/double_plant_rose_top"
    "item/pointed_dripstone"    = "blocks/pointed_dripstone_down_base"
}

# Pattern rules run in order; the first rule whose generated candidate exists in the
# valid set wins. {0} is the matched tail of the java name, with light_gray
# rewritten to Bedrock's legacy "silver" only for the families that still use it.
$patterns = @(
    @{ rx = '^wooden_(pickaxe|axe|shovel|hoe|sword|spear)$';  fmt = "items/wood_{0}" }
    @{ rx = '^golden_(pickaxe|axe|shovel|hoe|sword|boots|chestplate|helmet|leggings|horse_armor)$'; fmt = "items/gold_{0}" }
    @{ rx = '^golden_(.+)$';                                  fmt = "items/{0}_golden" }
    @{ rx = '^cooked_(.+)$';                                  fmt = "items/{0}_cooked" }
    @{ rx = '^raw_(.+)$';                                     fmt = "items/{0}_raw" }
    @{ rx = '^baked_(.+)$';                                   fmt = "items/{0}_baked" }
    @{ rx = '^poisonous_(.+)$';                               fmt = "items/{0}_poisonous" }
    @{ rx = '^(\w+)_spear$';                                  fmt = "items/spear/{0}_spear" }
    @{ rx = '^(\w+)_nautilus_armor$';                         fmt = "items/nautilus_armor/{0}_nautilus_armor" }
    @{ rx = '^(\w+)_harness$';                                fmt = "items/harness/harness_{0}" }
    @{ rx = '^(\w+)_bundle$';                                 fmt = "items/bundle_{0}" }
    @{ rx = '^(\w+)_bundle_open_back$';                       fmt = "items/bundle_{0}_open_back" }
    @{ rx = '^(\w+)_bundle_open_front$';                      fmt = "items/bundle_{0}_open_front" }
    @{ rx = '^(\w+)_candle$';                                 fmt = "items/candles/{0}_candle" }
    @{ rx = '^(\w+)_candle$';                                 fmt = "blocks/candles/{0}_candle" }
    @{ rx = '^(\w+)_seeds$';                                  fmt = "items/seeds_{0}" }
    @{ rx = '^(.+)_boat$';                                    fmt = "items/boat_{0}" }
    @{ rx = '^(.+)_chest_boat$';                              fmt = "items/chest_boat_{0}" }
    @{ rx = '^(.+)_minecart$';                                fmt = "items/minecart_{0}" }
    @{ rx = '^(.+)_horse_armor$';                             fmt = "items/{0}_horse_armor" }
    @{ rx = '^(.+)_door$';                                    fmt = "items/door_{0}" }
    @{ rx = '^(.+)_sign$';                                    fmt = "items/sign_{0}" }
    @{ rx = '^(.+)_hanging_sign$';                            fmt = "items/{0}_hanging_sign" }
    @{ rx = '^(.+)_bucket$';                                  fmt = "items/bucket_{0}" }
    @{ rx = '^(.+)_spawn_egg$';                               fmt = "items/spawn_eggs/spawn_egg_{0}" }
    @{ rx = '^(.+)_spawn_egg$';                               fmt = "items/spawn_egg_{0}" }
    @{ rx = '^(.+)_bed$';                                     fmt = "items/bed_{0}" }
    @{ rx = '^(.+)_dye$';                                     fmt = "items/dye_powder_{0}" }
    @{ rx = '^(\w+)_wool$';                                   fmt = "blocks/wool_colored_{0}" }
    @{ rx = '^(\w+)_concrete_powder$';                        fmt = "blocks/concrete_powder_{0}" }
    @{ rx = '^(\w+)_concrete$';                               fmt = "blocks/concrete_{0}" }
    @{ rx = '^(\w+)_glazed_terracotta$';                      fmt = "blocks/glazed_terracotta_{0}" }
    @{ rx = '^(\w+)_stained_glass_pane$';                     fmt = "blocks/glass_pane_top_{0}" }
    @{ rx = '^(\w+)_stained_glass$';                          fmt = "blocks/glass_{0}" }
    @{ rx = '^(\w+)_terracotta$';                             fmt = "blocks/hardened_clay_stained_{0}" }
    @{ rx = '^(\w+)_log$';                                    fmt = "blocks/log_{0}" }
    @{ rx = '^(\w+)_log$';                                    fmt = "blocks/{0}_log_side" }
    @{ rx = '^stripped_(\w+)_log$';                           fmt = "blocks/stripped_{0}_log" }
    @{ rx = '^stripped_(\w+)_log$';                           fmt = "blocks/stripped_{0}_log_side" }
    @{ rx = '^stripped_(\w+)_stem$';                          fmt = "blocks/huge_fungus/stripped_{0}_stem_side" }
    @{ rx = '^polished_(andesite|granite|diorite)$';          fmt = "blocks/stone_{0}_smooth" }
    @{ rx = '^(\w+)_sapling$';                                fmt = "blocks/sapling_{0}" }
    @{ rx = '^(\w+)_tulip$';                                  fmt = "blocks/flower_tulip_{0}" }
    @{ rx = '^(\w+)_leaves$';                                 fmt = "blocks/leaves_{0}" }
    @{ rx = '^(\w+)_planks$';                                 fmt = "blocks/planks_{0}" }
)

function Convert-ToBedrockTail([string]$tail, [string]$candidate) {
    # light_gray keeps its modern name everywhere except the legacy families.
    if ($tail -ne "light_gray") { return $candidate }
    $suffix = $candidate -replace '^(items|blocks)/', ''
    $legacy = @("bed_", "dye_powder_", "wool_colored_", "concrete_", "concrete_powder_", "glass_", "glazed_terracotta_", "hardened_clay_stained_")
    foreach ($prefix in $legacy) {
        if ($suffix.StartsWith($prefix)) { return $candidate -replace "light_gray", "silver" }
    }
    return $candidate
}

$map = [System.Collections.Generic.SortedDictionary[string, string]]::new([System.StringComparer]::Ordinal)
$unmatched = [System.Collections.Generic.SortedSet[string]]::new([System.StringComparer]::Ordinal)

foreach ($sprite in $java | Sort-Object) {
    $category, $name = $sprite.Split("/", 2)
    $sameCategory = if ($category -eq "item") { "items" } else { "blocks" }

    if ($valid.Contains("$sameCategory/$name")) { continue }  # formula path already works

    $target = $null
    if ($explicit.ContainsKey($sprite) -and $valid.Contains($explicit[$sprite])) {
        $target = $explicit[$sprite]
    }
    if (-not $target) {
        foreach ($rule in $patterns) {
            if ($name -notmatch $rule.rx) { continue }
            $candidate = $rule.fmt -f $Matches[1]
            $candidate = Convert-ToBedrockTail $Matches[1] $candidate
            if ($valid.Contains($candidate)) { $target = $candidate; break }
        }
    }
    if ($target) {
        $map[$sprite] = $target
    } else {
        [void]$unmatched.Add($sprite)
    }
}

$lines = foreach ($kv in $map.GetEnumerator()) { "$($kv.Key)=$($kv.Value)" }
[System.IO.File]::WriteAllText("$res\java-name-map.txt", ($lines -join "`n") + ($lines.Count ? "`n" : ""))
"mapped: $($map.Count)   unmatched: $($unmatched.Count)"
[System.IO.File]::WriteAllLines("$work\unmatched.txt", $unmatched)
