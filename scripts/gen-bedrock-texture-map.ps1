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
    $json = Get-Content "$work\$file" -Raw | ConvertFrom-Json
    foreach ($prop in $json.texture_data.PSObject.Properties) {
        $value = $prop.Value.textures
        $paths = switch ($value) {
            { $_ -is [string] } { , @($_) }
            { $_ -is [array] }  { $_ }
            default             { if ($value.PSObject.Properties["path"]) { , @($value.path) } else { , @() } }
        }
        foreach ($path in $paths) {
            if ($path -notmatch '^textures/(items|blocks)/[^/]+(/[^/]+)*$') { continue }
            [void]$valid.Add($path.Substring("textures/".Length))
        }
    }
}
# Files that exist in the vanilla resource pack but are not aliased in either texture
# json (verified by fetching the raw file): the pre-colored carried grass side.
[void]$valid.Add("blocks/grass_side_carried")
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
