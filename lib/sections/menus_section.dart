// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../widgets/art.dart';
import '../widgets/scroll_repaint.dart';
import '../widgets/section_page.dart';

/// Part 7 — menus: pull-down menus (`GlassMenuItem`) that grow out of a
/// `GlassButton` or a `GlassBarItem` with UIKit's liquid morph (icons,
/// checkmarks, dividers, destructive items, submenus; slide a finger from
/// the button onto a row and lift to choose it), `GlassContextMenu` (hold a
/// photo: it lifts over the dimmed screen and its menu opens beside it) and
/// `GlassEditMenu` (select a word). Usage as in the kit's README and its
/// showcase (explore.dart, plan.dart, studio.dart).
class MenusSection extends StatefulWidget {
  const MenusSection({super.key});

  @override
  State<MenusSection> createState() => _MenusSectionState();
}

class _MenusSectionState extends State<MenusSection> {
  String _sort = 'Name';
  String _show = 'All';
  String _last = 'Nothing chosen yet';
  final Set<String> _saved = <String>{'lisbon'};

  static const List<String> _gallery = <String>[
    'lisbon',
    'yosemite',
    'neuschwanstein',
    'wanaka',
    'golden_gate',
  ];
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
      children: <Widget>[
        const Caption('Pull-down menus · from glass buttons'),
        Stage(
          photo: 'jellyfish',
          height: 150,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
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
              const SizedBox(height: 16),
              // Wraps onto a second line where the screen is narrow, never
              // past its edge; a rounded rectangle (the showcase's card
              // radius, explore.dart) so two lines keep their corners clear.
              Glass(
                radius: 22,
                child: Pill(
                  'Sort: $_sort · Show: $_show · Last: $_last',
                  icon: CupertinoIcons.checkmark_alt,
                  wrap: true,
                ),
              ),
            ],
          ),
        ),
        const Caption('Context menus · hold a photo'),
        // A gallery row, as a folder in a photo app: each photo at its own
        // shape (these are square, 1000 x 1000), 200pt, cropped by
        // BoxFit.cover only where a photo is not square, side by side and
        // scrolled sideways; not shrunk to fit them all on the screen.
        // Photos only: the menu and the lifted photo are drawn in the
        // overlay, so the list moves this row instead of repainting it.
        PlainItem(
          child: SizedBox(
            height: 200,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: _gallery.length,
              separatorBuilder: (BuildContext context, int i) =>
                  const SizedBox(width: 12),
              itemBuilder: (BuildContext context, int i) {
                final String photo = _gallery[i];
                return GlassContextMenu(
                  items: <GlassMenuItem>[
                    GlassMenuItem(
                      label: _saved.contains(photo) ? 'Saved' : 'Save',
                      icon: _saved.contains(photo)
                          ? CupertinoIcons.heart_fill
                          : CupertinoIcons.heart,
                      onPressed: () => setState(
                        () => _saved.contains(photo)
                            ? _saved.remove(photo)
                            : _saved.add(photo),
                      ),
                    ),
                    GlassMenuItem(
                      label: 'Share',
                      icon: CupertinoIcons.share,
                      onPressed: () => _chose('Share $photo'),
                    ),
                    GlassMenuItem(
                      label: 'Show on Map',
                      icon: CupertinoIcons.map,
                      onPressed: () => _chose('Map $photo'),
                    ),
                    const GlassMenuItem.divider(),
                    GlassMenuItem(
                      label: 'Not Interested',
                      icon: CupertinoIcons.hand_thumbsdown,
                      destructive: true,
                      onPressed: () => _chose('Not Interested'),
                    ),
                  ],
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Photo(photo, radius: 22),
                  ),
                );
              },
            ),
          ),
        ),
        const Caption('Edit menu · select a word'),
        // As the kit's showcase's notes: a plain grouped section
        // (example/lib/showcase/plan.dart, NOTES). Its edit menu is drawn in
        // the overlay, so the list moves it instead of repainting it.
        PlainItem(
          child: Group(
            children: <Widget>[
              CupertinoTextField(
                controller: _notes,
                maxLines: null,
                padding: const EdgeInsets.all(16),
                decoration: null,
                style: TextStyle(
                  fontSize: 17,
                  height: 1.35,
                  color: CupertinoColors.label.resolveFrom(context),
                ),
                contextMenuBuilder: GlassEditMenu.builder,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
