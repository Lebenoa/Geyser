# Forcetus fork of Geyser

**This is a maintained fork of [GeyserMC/Geyser](https://github.com/GeyserMC/Geyser).**
Upstream stays untouched; everything local lives on the branch
`forcetus/26.3-dialog-sprites` (fork point tag `forcetus-v0.31.22-patch.1` = upstream `4808a4492`).

## Why this fork exists

Our server's shop and auction menus are Paper **dialogs** whose button labels embed
vanilla **object components** (atlas item sprites). Java clients render these sprites
natively. Geyser's dialog translation does not handle object components:

- The label is dropped entirely and Geyser logs
  `Expected tag to be a literal string, a list of components, or a component object with a text/translate key`
  on every send — Bedrock players see blank or garbage buttons.
  Tracked upstream as GeyserMC/Geyser **#6499**.
- [PR #6502](https://github.com/GeyserMC/Geyser/pull/6502) proposed a fix (preserve
  surrounding text + map the first atlas sprite to a Bedrock `FormImage.Type.PATH`
  button icon), but it was **rejected** by the maintainers
  ("mapping object components isn't in scope") and closed unmerged.

We need the feature, so this fork carries the port.

## What the patch changes (4 files, ~120 lines)

| File | Change |
|---|---|
| `session/dialog/DialogButton.java` | carries an optional `FormImage` icon extracted from the raw NBT label; atlas sprite → Bedrock texture path mapping (`item/x → textures/items/x`, `block/x → textures/blocks/x`, vanilla `minecraft:items`/`minecraft:blocks` atlases only, unmatched names resolve to *no icon*) |
| `session/dialog/DialogWithButtons.java` | SimpleForm buttons attach the icon when present |
| `session/dialog/NoticeDialog.java` | same for the notice OK button |
| `translator/text/MessageTranslator.java` | object components are stripped from Bedrock text (they cannot render and previously leaked their representation); children and style survive |

## Building

JDK 21 (Geyser's Lombok does not tolerate newer JDKs; the bundled toolchain target is 21):

```bash
export JAVA_HOME=/path/to/jdk-21
./gradlew :velocity:shadowJar
# → bootstrap/velocity/build/libs/Geyser-Velocity.jar
```

## Updating to a newer upstream

```bash
git fetch origin
git rebase origin/master          # or merge; resolve in the 4 touched files
./gradlew :bootstrap:velocity:shadowJar
```

The 4-file surface is small; the only historical conflict was dialog-class refactoring.

The weekly upstream merge is automated by `.github/workflows/merge-upstream.yml`
(Mon 03:00 UTC, or on demand via workflow_dispatch; schedule runs can lag by
hours). The run pushes with its own `GITHUB_TOKEN`, which is why the file declares
`permissions: contents: write` — this repository's default workflow permissions
are read-only. If a Monday run ever fails to push with a 403, re-add a
fine-grained PAT (Contents: Read+Write on this repo) as the `GEYSER_PUSH_TOKEN`
secret and use it in the Push step.

## Deployment target

`bootstrap/velocity/build/libs/Geyser-Velocity.jar` → the Velocity proxy's
`plugins/Geyser-Velocity.jar` on the Forcetus dev server (`local-ls`), then
`systemctl --user restart velocity.service`. Built from upstream commit `4808a4492`
(the same commit the previously deployed jar was built from), so the only delta is
the patch itself.
