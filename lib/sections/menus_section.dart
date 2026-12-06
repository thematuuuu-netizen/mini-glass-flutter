// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../debug/rebuild_counter.dart';
import '../design/tokens.dart';
import '../widgets/art.dart';
import '../widgets/section_page.dart';

/// Menus: pull-down menus (`GlassMenuItem`) that grow out of a
/// `GlassButton` or a `GlassBarItem` with UIKit's liquid morph (icons,
/// checkmarks, dividers, destructive items, submenus; slide a finger from
/// the button onto a row and lift to choose it), `GlassContextMenu` (hold a
/// photo: it lifts over the dimmed screen and its menu opens beside it) and
/// `GlassEditMenu` (select a word). Usage as in the kit's README and its
/// showcase (explore.dart, plan.dart, studio.dart).
///
/// ```text
/// compact                           regular
/// Menus                       (=)   Menus                            (=)
/// PULL-DOWN MENUS                   PULL-DOWN MENUS       CHOSEN
/// (Sort v)(...)(New v)(Share v)     (Sort v)(...)(New v)  [Sort    Name]
/// CHOSEN                                                  [Show     All]
/// [Sort order             Name]     CONTEXT MENUS
/// [Show                    All]     [photo][photo][photo][photo][photo]
/// [Last chosen         Nothing]      Lisbon Yosemite ...
/// CONTEXT MENUS                     EDIT MENU
/// [photo][photo][ph ->              [Select a word in this note: ...   ]
///  Lisbon Yosemite
/// EDIT MENU
/// [Select a word in this note ...]
/// ```
class MenusSection extends StatefulWidget {
  const MenusSection({super.key});

  @override
  State<MenusSection> createState() => _MenusSectionState();
}

class _MenusSectionState extends State<MenusSection> {
  String _sort = 'Name';
  String _show = 'All';
  String _last = 'Nothing yet';
  final Set<String> _saved = <String>{'lisbon'};

  static const List<(String, String)> _gallery = <(String, String)>[
    ('lisbon', 'Lisbon'),
    ('yosemite', 'Yosemite'),
    ('neuschwanstein', 'Neuschwanstein'),
    ('wanaka', 'Wanaka'),
    ('golden_gate', 'Golden Gate'),
  ];

  /// A gallery photo's side (liquidum's showcase photo tile, 200pt).
  static const double _tile = 200;
  final TextEditingController _notes = TextEditingController(
    text:
        'Select a word in this note: the edit menu opens on a capsule of '
        'glass by the selection. Actions that don\u2019t fit give way to a '
        'chevron that opens the full menu.',
  );

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  void _chose(String what) => setState(() => _last = what);

  @override
  Widget build(BuildContext context) {
    RebuildCounter.record(MenusSection);
    final AppTokens t = context.tokens;
    return SectionPage(
      title: 'Menus',
      actions: <GlassBarItem>[
        // A bar item's menu, with a submenu (the showcase's Explore sort).
        GlassBarItem(
          icon: CupertinoIcons.line_horizontal_3_decrease,
          semanticLabel: 'Filter',
          menu: <GlassMenuItem>[
            for (final String by in const <String>['Popular', 'Nearest', 'Price'])
              GlassMenuItem(
                label: by,
                checked: _sort == by,
                onPressed: () => setState(() => _sort = by),
              ),
            const GlassMenuItem.divider(),
            GlassMenuItem.submenu(
              label: 'Season',
              icon: CupertinoIcons.sun_max,
              items: <GlassMenuItem>[
                for (final String s in const <String>[
                  'Spring',
                  'Summer',
                  'Autumn',
                  'Winter',
                ])
                  GlassMenuItem(label: s, onPressed: () => _chose(s)),
              ],
            ),
            GlassMenuItem(
              label: 'Saved Only',
              icon: CupertinoIcons.heart,
              onPressed: () => _chose('Saved Only'),
            ),
          ],
        ),
      ],
      slots: <SectionSlot>[
        SectionSlot.pair(
          (BuildContext context) => Block(
            caption: 'Pull-down menus',
            footer: 'Touch a button: its menu grows out of it. Slide onto '
                'a row and lift to choose it.',
            framed: false,
            child: Wrap(
              spacing: t.space8,
              runSpacing: t.space12,
              children: <Widget>[
                // The README's menu.
                GlassButton(
                  label: 'Sort',
                  icon: CupertinoIcons.arrow_up_arrow_down,
                  menu: <GlassMenuItem>[
                    GlassMenuItem(
                      label: 'Name',
                      checked: _sort == 'Name',
                      onPressed: () => setState(() => _sort = 'Name'),
                    ),
                    GlassMenuItem(
                      label: 'Date',
                      checked: _sort == 'Date',
                      onPressed: () => setState(() => _sort = 'Date'),
                    ),
                    const GlassMenuItem.divider(),
                    GlassMenuItem.submenu(
                      label: 'Show',
                      items: <GlassMenuItem>[
                        for (final String s in const <String>[
                          'All',
                          'Favorites',
                          'Shared',
                        ])
                          GlassMenuItem(
                            label: s,
                            checked: _show == s,
                            onPressed: () => setState(() => _show = s),
                          ),
                      ],
                    ),
                    GlassMenuItem(
                      label: 'Delete All',
                      icon: CupertinoIcons.trash,
                      destructive: true,
                      onPressed: () => _chose('Delete All'),
                    ),
                  ],
                ),
                GlassButton(
                  icon: CupertinoIcons.ellipsis,
                  menu: <GlassMenuItem>[
                    GlassMenuItem(
                      label: 'Copy',
                      icon: CupertinoIcons.doc_on_doc,
                      onPressed: () => _chose('Copy'),
                    ),
                    GlassMenuItem(
                      label: 'Duplicate',
                      icon: CupertinoIcons.plus_square_on_square,
                      onPressed: () => _chose('Duplicate'),
                    ),
                    GlassMenuItem(
                      label: 'Rename',
                      icon: CupertinoIcons.pencil,
                      onPressed: () => _chose('Rename'),
                    ),
                    const GlassMenuItem.divider(),
                    GlassMenuItem(
                      label: 'Delete',
                      icon: CupertinoIcons.trash,
                      destructive: true,
                      onPressed: () => _chose('Delete'),
                    ),
                  ],
                ),
                GlassButton(
                  label: 'New',
                  icon: CupertinoIcons.add,
                  prominent: true,
                  menu: <GlassMenuItem>[
                    GlassMenuItem(
                      label: 'Song',
                      icon: CupertinoIcons.music_note_2,
                      onPressed: () => _chose('New Song'),
                    ),
                    GlassMenuItem(
                      label: 'Project',
                      icon: CupertinoIcons.folder,
                      onPressed: () => _chose('New Project'),
                    ),
                    GlassMenuItem(
                      label: 'Playlist',
                      icon: CupertinoIcons.music_albums,
                      onPressed: () => _chose('New Playlist'),
                    ),
                  ],
                ),
                GlassButton(
                  label: 'Share',
                  style: GlassStyle.clear,
                  menu: <GlassMenuItem>[
                    GlassMenuItem(
                      label: 'Messages',
                      icon: CupertinoIcons.chat_bubble,
                      onPressed: () => _chose('Messages'),
                    ),
                    GlassMenuItem(
                      label: 'Mail',
                      icon: CupertinoIcons.mail,
                      onPressed: () => _chose('Mail'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          (BuildContext context) => Block(
            caption: 'Chosen',
            plain: true,
            child: Group(
              children: <Widget>[
                GroupRow(label: 'Sort order', trailing: _Value(_sort)),
                GroupRow(label: 'Show', trailing: _Value(_show)),
                GroupRow(label: 'Last chosen', trailing: _Value(_last)),
              ],
            ),
          ),
        ),
        // A gallery row, as a folder in a photo app (liquidum's showcase
        // photo tiles): square photos 200pt, a name under each, scrolled
        // sideways to the screen's edges. Photos only: the menu and the
        // lifted photo are drawn in the overlay, so the list moves this row
        // instead of repainting it.
        SectionSlot.single(
          (BuildContext context) => Block(
            caption: 'Context menus',
            footer: 'Hold a photo: it lifts over the dimmed screen and its '
                'menu opens beside it.',
            framed: false,
            bleed: true,
            plain: true,
            child: Builder(
              builder: (BuildContext context) {
                final EdgeInsets page = PageInsets.of(context);
                final TextScaler scaler = MediaQuery.textScalerOf(context);
                final double names =
                    t.space8 +
                    (scaler.scale(t.body) + scaler.scale(t.label)) * 1.3;
                return SizedBox(
                  height: _tile + names,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.only(left: page.left, right: page.right),
                    itemCount: _gallery.length,
                    separatorBuilder: (BuildContext context, int i) =>
                        SizedBox(width: t.space12),
                    itemBuilder: (BuildContext context, int i) {
                      final (String photo, String name) = _gallery[i];
                      final bool saved = _saved.contains(photo);
                      return SizedBox(
                        width: _tile,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            SizedBox.square(
                              dimension: _tile,
                              child: GlassContextMenu(

                                items: <GlassMenuItem>[
                                  GlassMenuItem(
                                    label: saved ? 'Saved' : 'Save',
                                    icon: saved
                                        ? CupertinoIcons.heart_fill
                                        : CupertinoIcons.heart,
                                    onPressed: () => setState(
                                      () => saved
                                          ? _saved.remove(photo)
                                          : _saved.add(photo),
                                    ),
                                  ),
                                  GlassMenuItem(
                                    label: 'Share',
                                    icon: CupertinoIcons.share,
                                    onPressed: () => _chose('Share $name'),
                                  ),
                                  GlassMenuItem(
                                    label: 'Show on Map',
                                    icon: CupertinoIcons.map,
                                    onPressed: () =>
                                        _chose('$name on the map'),
                                  ),
                                  const GlassMenuItem.divider(),
                                  GlassMenuItem(
                                    label: 'Not Interested',
                                    icon: CupertinoIcons.hand_thumbsdown,
                                    destructive: true,
                                    onPressed: () => _chose('Not Interested'),
                                  ),
                                ],
                                child: Photo(
                                  photo,
                                  radius: t.radiusPhoto,
                                  semanticLabel: name,
                                ),
                              ),
                            ),
                            SizedBox(height: t.space8),
                            Padding(
                              padding: EdgeInsetsDirectional.only(
                                start: t.space4,
                              ),
                              child: Text(
                                name,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: t.body,
                                  fontWeight: t.emphasis,
                                  color: Block.captionColor(context),
                                ),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsetsDirectional.only(
                                start: t.space4,
                              ),
                              child: Text(
                                saved ? 'Saved' : 'Hold for its menu',
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: t.label,
                                  fontWeight: t.regular,
                                  color: Block.captionColor(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ),
        // As the kit's showcase's notes: a plain grouped list
        // (example/lib/showcase/plan.dart, NOTES). Its edit menu is drawn
        // in the overlay, so the list moves it instead of repainting it.
        SectionSlot.single(
          (BuildContext context) => Block(
            caption: 'Edit menu',
            plain: true,
            child: Group(
              children: <Widget>[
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
                  // A touch anywhere else (a menu button, a photo held for
                  // its menu) puts the keyboard away first, so no menu opens
                  // over a keyboard (skill 21, unfocus-before-modal). The
                  // edit menu is in the field's own tap region.
                  onTapOutside: (PointerDownEvent _) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A row's value, at its end, in the secondary label colour; it wraps
/// rather than being cut off.
class _Value extends StatelessWidget {
  const _Value(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Flexible(
      child: Text(
        text,
        textAlign: TextAlign.end,
        style: TextStyle(
          fontSize: t.body,
          fontWeight: t.regular,
          color: t.colors.secondaryLabel.resolveFrom(context),
        ),
      ),
    );
  }
}
