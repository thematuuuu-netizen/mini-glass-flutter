# Fix: the keyboard stays up when a menu opens on the Menus tab

Follow the steps in order. Change only what this plan names.

- **Link**: https://flutterpro.design/details/md/unfocus-before-modal
- **Needs new dependency**: no

## Why

On the Menus tab the note field can be focused while the pull-down buttons and the held photos open menus. The menus are the kit's (`GlassButton(menu:)`, `GlassContextMenu`), so their opening handlers cannot call `unfocus()`. The keyboard then stays up under the menu, covering half of it.

## Where

`lib/sections/menus_section.dart`, the Edit menu block (before this fix):

```dart
              CupertinoTextField(
                key: const ValueKey<String>('menus-note'),
                controller: _notes,
                maxLines: null,
                padding: EdgeInsets.all(t.space16),
                decoration: null,
                style: TextStyle(
                  fontSize: t.body,
                  fontWeight: t.regular,
                  color: t.colors.label.resolveFrom(context),
                ),
                contextMenuBuilder: GlassEditMenu.builder,
              ),
```

## The fix

The field unfocuses itself on any touch outside it, which comes before the kit opens its menu. The edit menu belongs to the field's tap region, so using it does not close the keyboard.

```dart
                contextMenuBuilder: GlassEditMenu.builder,
                onTapOutside: (PointerDownEvent _) =>
                    FocusManager.instance.primaryFocus?.unfocus(),
```

## Steps

1. Add `onTapOutside` to the note's `CupertinoTextField`, as above.
2. Change nothing in the kit or in any other section.

## Check it

- `flutter analyze` reports 0 errors.
- `grep -n "onTapOutside" lib/sections/menus_section.dart` finds exactly 1 line.

## Don't touch

The kit's menus, `GlassEditMenu.builder`, the field's text, padding and style.

## STOP if

The edit menu closes the keyboard when one of its actions is tapped. That would mean the toolbar is outside the field's tap region; report it rather than working around it.

## When you're done

Tick P1-7 in `BUILD_CHECKLIST.md`. The phone check is open: focus the note, then touch "Sort", and the keyboard should go down as the menu opens.
