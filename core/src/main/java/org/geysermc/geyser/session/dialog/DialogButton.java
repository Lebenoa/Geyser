/*
 * Copyright (c) 2025 GeyserMC. http://geysermc.org
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in
 * all copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
 * THE SOFTWARE.
 *
 * @author GeyserMC
 * @link https://github.com/GeyserMC/Geyser
 */

package org.geysermc.geyser.session.dialog;

import net.kyori.adventure.text.Component;
import org.cloudburstmc.nbt.NbtMap;
import org.geysermc.cumulus.util.FormImage;
import org.geysermc.geyser.GeyserImpl;
import org.geysermc.geyser.registry.java.JavaRegistryProvider;
import org.geysermc.geyser.session.dialog.action.DialogAction;
import org.geysermc.geyser.translator.text.MessageTranslator;
import net.kyori.adventure.text.serializer.plain.PlainTextComponentSerializer;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;

public record DialogButton(Component label, Optional<FormImage> icon, Optional<DialogAction> action) {

    public DialogButton(Component label, Optional<DialogAction> action) {
        this(label, Optional.empty(), action);
    }

    public static List<DialogButton> readList(JavaRegistryProvider registries, List<NbtMap> tag) {
        if (tag == null) {
            return List.of();
        }
        List<DialogButton> buttons = new ArrayList<>();
        for (NbtMap map : tag) {
            buttons.add(read(registries, map).orElseThrow()); // Should never throw because we know map is a NbtMap
        }
        return buttons;
    }

    public static Optional<DialogButton> read(JavaRegistryProvider registries, Object tag) {
        if (!(tag instanceof NbtMap map)) {
            return Optional.empty();
        }
        Object labelTag = map.get("label");
        Component label = MessageTranslator.stripObjectComponents(MessageTranslator.componentFromNbtTag(labelTag));
        NbtMap sprite = findSprite(labelTag);
        Optional<FormImage> icon = iconFromLabel(sprite);
        if (sprite != null) {
            label = trimLeadingBlankLines(label, icon.isPresent());
        }
        return Optional.of(new DialogButton(
            label,
            icon,
            DialogAction.read(registries, map.get("action"))));
    }

    /**
     * Java allows a button label to embed an atlas sprite (an {@code type: "object"} component). Bedrock cannot render
     * a sprite inside text, but a SimpleForm button can show an image next to its text, so we surface the first sprite
     * in the label as the button's icon. GeyserMC/Geyser#6499.
     */
    private static Optional<FormImage> iconFromLabel(NbtMap sprite) {
        if (sprite == null) {
            return Optional.empty();
        }
        return spriteTexturePath(sprite.getString("atlas", ""), sprite.getString("sprite", ""))
            .map(path -> FormImage.of(FormImage.Type.PATH, path));
    }

    /**
     * Recursively searches a label component for the first atlas sprite ({@code type: "object"} with a {@code sprite}).
     *
     * <p>Vanilla serializes atlas sprites without a {@code type} field (verified on 26.3: a sprite component round-trips
     * as {@code {atlas: "minecraft:items", sprite: "minecraft:item/diamond"}}), so the sprite key itself is the marker:
     * it is object-specific (player-head objects carry a {@code player} key instead).</p>
     */
    private static NbtMap findSprite(Object tag) {
        if (tag instanceof NbtMap map) {
            // The sprite key is object-specific; player-head objects carry a "player" key instead.
            if (map.containsKey("sprite")) {
                return map;
            }
            Object extra = map.get("extra");
            if (extra != null) {
                return findSprite(extra);
            }
        } else if (tag instanceof List<?> list) {
            for (Object entry : list) {
                NbtMap found = findSprite(entry);
                if (found != null) {
                    return found;
                }
            }
        }
        return null;
    }

    /**
     * Best-effort translation of a Java atlas sprite to the equivalent vanilla Bedrock texture path.
     *
     * <p>Bedrock's vanilla texture files keep many legacy names (dyes are {@code dye_powder_*}, wool is
     * {@code wool_colored_*}, logs are {@code log_*}, ...), so the candidate path is first looked up in
     * {@code assets/geyser/bedrock/java-name-map.txt} (generated by scripts/gen-bedrock-texture-map.ps1)
     * and then validated against {@code assets/geyser/bedrock/valid-textures.txt}, the file list of the
     * vanilla Bedrock resource pack. A sprite with no Bedrock counterpart resolves to no icon - the client
     * would otherwise render its missing-texture checkerboard instead.</p>
     */
    public static Optional<String> spriteTexturePath(String atlas, String sprite) {
        if (!atlas.isEmpty() && !atlas.equals("minecraft:items") && !atlas.equals("minecraft:blocks")) {
            return Optional.empty();
        }
        // Sprites may be namespaced (e.g. "minecraft:item/barrier"); we only care about the path.
        int colon = sprite.indexOf(':');
        if (colon != -1) {
            sprite = sprite.substring(colon + 1);
        }
        int slash = sprite.indexOf('/');
        if (slash == -1) {
            return Optional.empty();
        }
        String prefix = sprite.substring(0, slash);
        if (!prefix.equals("item") && !prefix.equals("block")) {
            return Optional.empty();
        }
        String suffix = sprite.substring(slash + 1);
        String category = prefix.equals("item") ? "items" : "blocks";
        String mapped = NAME_MAP.getOrDefault(prefix + "/" + suffix, category + "/" + suffix);
        if (!VALID_TEXTURES.contains(mapped)) {
            return Optional.empty();
        }
        return Optional.of("textures/" + mapped);
    }

    private static final Set<String> VALID_TEXTURES = loadLines("valid-textures.txt");
    private static final Map<String, String> NAME_MAP = loadMap("java-name-map.txt");

    private static BufferedReader resourceReader(String name) {
        var stream = DialogButton.class.getResourceAsStream("/assets/geyser/bedrock/" + name);
        return stream == null ? null : new BufferedReader(new InputStreamReader(stream, StandardCharsets.UTF_8));
    }

    private static Set<String> loadLines(String name) {
        Set<String> lines = new HashSet<>();
        try (BufferedReader reader = resourceReader(name)) {
            if (reader == null) {
                return lines;
            }
            String line;
            while ((line = reader.readLine()) != null) {
                if (!line.isBlank()) {
                    lines.add(line.trim());
                }
            }
        } catch (IOException e) {
            GeyserImpl.getInstance().getLogger().warning("Could not read bedrock/" + name + ": " + e.getMessage());
        }
        return lines;
    }

    private static Map<String, String> loadMap(String name) {
        Map<String, String> map = new HashMap<>();
        try (BufferedReader reader = resourceReader(name)) {
            if (reader == null) {
                return map;
            }
            String line;
            while ((line = reader.readLine()) != null) {
                if (line.isBlank()) {
                    continue;
                }
                int equals = line.indexOf('=');
                if (equals > 0) {
                    map.put(line.substring(0, equals).trim(), line.substring(equals + 1).trim());
                }
            }
        } catch (IOException e) {
            GeyserImpl.getInstance().getLogger().warning("Could not read bedrock/" + name + ": " + e.getMessage());
        }
        return map;
    }

    /**
     * A Java button label laid out as sprite + newline + text leaves blank leading lines once the sprite is stripped,
     * which pushes the Bedrock button text down. Drop those leading blank children; when nothing but blanks remains
     * and there is no icon to show, keep the original label so the button is not left entirely empty.
     */
    private static Component trimLeadingBlankLines(Component label, boolean hasIcon) {
        List<Component> children = new ArrayList<>(label.children());
        while (!children.isEmpty()) {
            String plain;
            try {
                plain = PlainTextComponentSerializer.plainText().serialize(children.get(0));
            } catch (RuntimeException e) {
                break;
            }
            if (!plain.isBlank()) {
                break;
            }
            children.remove(0);
        }
        if (children.isEmpty() && !hasIcon) {
            return label;
        }
        return label.children(children);
    }
}
