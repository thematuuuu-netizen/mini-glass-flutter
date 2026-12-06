// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../debug/rebuild_counter.dart';
import '../design/tokens.dart';
import '../widgets/art.dart';
import '../widgets/backdrop_keep_alive.dart';
import '../widgets/pressable.dart';
import '../widgets/scroll_repaint.dart';
import '../widgets/section_page.dart';

/// Navigation bars and toolbars: the kit's `GlassPage` (a
/// navigation bar of glass at the top, a toolbar or a search field at the
/// bottom, content scrolling under them with UIKit's scroll-edge effect, a
/// large title) and `GlassBarItem` (icons side by side share one capsule; a
/// label or a prominent item gets its own; `GlassBarItem.space()`).
/// Between two `GlassPage`s a push or a pop morphs the bars; holding the
/// back button lists the pages under it. Usage as in the kit's README, its
/// playground's `_BarsPage` and its showcase's `PlacePage`.
class BarsSection extends StatefulWidget {
  const BarsSection({super.key});

  @override
  State<BarsSection> createState() => _BarsSectionState();
}

class _BarsSectionState extends State<BarsSection> {
  bool _editing = false;
  String _sort = 'Name';

  // Over the tab bar, as UIKit's hidesBottomBarWhenPushed (the showcase).
  void _push(BuildContext context, Widget page) =>
      Navigator.of(context, rootNavigator: true).push(
        CupertinoPageRoute<void>(builder: (BuildContext context) => page),
      );

  @override
  Widget build(BuildContext context) {
    RebuildCounter.record(BarsSection);
    final AppTokens t = context.tokens;
    final Widget chevron = Icon(
      CupertinoIcons.chevron_forward,
      size: t.iconSmall,
      color: t.colors.secondaryLabel.resolveFrom(context),
    );
    Widget thumb(String photo) => SizedBox.square(
      dimension: t.target,
      child: Photo.thumbnail(photo, radius: t.radiusInner),
    );
    return SectionPage(
      title: 'Bars',
      actions: <GlassBarItem>[
        // Icons side by side share one capsule.
        GlassBarItem(
          icon: CupertinoIcons.arrow_up_arrow_down,
          semanticLabel: 'Sort',
          menu: <GlassMenuItem>[
            for (final String by in const <String>['Name', 'Date', 'Size'])
              GlassMenuItem(
                label: by,
                checked: _sort == by,
                onPressed: () => setState(() => _sort = by),
              ),
          ],
        ),
        GlassBarItem(
          icon: CupertinoIcons.add,
          semanticLabel: 'Add',
          onPressed: () => _push(context, const _AlbumsPage()),
        ),
        // A label (or a prominent item) gets its own capsule.
        GlassBarItem(
          label: _editing ? 'Done' : 'Edit',
          prominent: _editing,
          onPressed: () => setState(() => _editing = !_editing),
        ),
      ],
      slots: <SectionSlot>[
        // A list of pages to push, as iOS lists them: the content is
        // plain, the glass is the bars (skill 10: glass is the floating
        // functional layer).
        SectionSlot.single(
          (BuildContext context) => Block(
            caption: 'Pages with UIKit\u2019s bars',
            footer: 'Push one: the bars morph between the pages. Hold the '
                'back button to list the pages under it.',
            plain: true,
            child: Group(
              children: <Widget>[
                GroupRow(
                  leading: thumb('milky_way'),
                  label: 'Albums',
                  subtitle: 'A large title, a menu, a toolbar with a '
                      'prominent item',
                  trailing: chevron,
                  onTap: () => _push(context, const _AlbumsPage()),
                ),
                GroupRow(
                  leading: thumb('aurora'),
                  label: 'Search',
                  subtitle: 'A search field at the bottom',
                  trailing: chevron,
                  onTap: () => _push(context, const _AlbumsPage(search: true)),
                ),
                GroupRow(
                  leading: thumb('fjords'),
                  label: 'A place',
                  subtitle: 'A photo under the bar, glass chips, a toolbar',
                  trailing: chevron,
                  onTap: () => _push(context, const _PlacePage()),
                ),
              ],
            ),
          ),
        ),
        SectionSlot.single(
          (BuildContext context) => Block(
            caption: 'This page\u2019s bar',
            footer: 'Sort and Add share one capsule; a label gets its own, '
                'and turns prominent while editing.',
            plain: true,
            child: Group(
              children: <Widget>[
                GroupRow(label: 'Sort order', trailing: _Value(_sort)),
                GroupRow(
                  label: 'Editing',
                  trailing: _Value(_editing ? 'On' : 'Off'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A row's value, at its end, in the secondary label colour.
class _Value extends StatelessWidget {
  const _Value(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Text(
      text,
      style: TextStyle(
        fontSize: t.body,
        fontWeight: t.regular,
        color: t.colors.secondaryLabel.resolveFrom(context),
      ),
    );
  }
}

/// A page with UIKit's bars over a colorful list: a large title, a back
/// button, actions and a toolbar, or a search field (the kit's playground's
/// `_BarsPage`).
class _AlbumsPage extends StatefulWidget {
  const _AlbumsPage({this.search = false});

  final bool search;

  @override
  State<_AlbumsPage> createState() => _AlbumsPageState();
}

class _AlbumsPageState extends State<_AlbumsPage> {
  String _query = '';

  /// The albums as data (Fix Prompt 9, Phase D): a real list, so a delete
  /// removes an album instead of a count going down. Was a row count.
  final List<int> _albums = List<int>.generate(40, (int i) => i);

  /// What the list shows: the albums matching the search.
  List<int> get _rows => <int>[
    for (final int i in _albums)
      if ('Album ${i + 1}'.toLowerCase().contains(_query.toLowerCase())) i,
  ];

  void _add() => setState(
    () => _albums.add(_albums.isEmpty ? 0 : _albums.last + 1),
  );

  /// The toolbar's and the menu's Delete. This demo list has no selection
  /// (nowhere to tap to pick a row), so Delete takes the top row of what
  /// is on screen — the one the eye is on.
  void _deleteTop() {
    final List<int> shown = _rows;
    if (shown.isEmpty) {
      return;
    }
    setState(() => _albums.remove(shown.first));
  }

  @override
  Widget build(BuildContext context) {
    final List<int> rows = _rows;
    return SafeGlassPage(
      title: widget.search ? 'Search' : 'Albums',
      largeTitle: true,
      onBack: () => Navigator.of(context).pop(),
      actions: widget.search
          ? const <GlassBarItem>[]
          : <GlassBarItem>[
              GlassBarItem(
                icon: CupertinoIcons.ellipsis,
                semanticLabel: 'More',
                menu: <GlassMenuItem>[
                  GlassMenuItem(
                    label: 'Share',
                    icon: CupertinoIcons.share,
                    onPressed: () {},
                  ),
                  GlassMenuItem(
                    label: 'Favorite',
                    icon: CupertinoIcons.star,
                    onPressed: () {},
                  ),
                  const GlassMenuItem.divider(),
                  GlassMenuItem(
                    label: 'Delete',
                    icon: CupertinoIcons.trash,
                    destructive: true,
                    onPressed: _deleteTop,
                  ),
                ],
              ),
              GlassBarItem(
                icon: CupertinoIcons.add,
                semanticLabel: 'Add',
                onPressed: _add,
              ),
            ],
      toolbar: widget.search
          ? const <GlassBarItem>[]
          : <GlassBarItem>[
              GlassBarItem(
                icon: CupertinoIcons.trash,
                semanticLabel: 'Delete',
                onPressed: _deleteTop,
              ),
              const GlassBarItem.space(),
              GlassBarItem(
                icon: CupertinoIcons.share,
                semanticLabel: 'Share',
                onPressed: () {},
              ),
              const GlassBarItem.space(),
              GlassBarItem(
                label: 'Done',
                prominent: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
      onSearchChanged: widget.search
          ? (String q) => setState(() => _query = q)
          : null,
      child: ListView.builder(
        itemCount: rows.length,
        itemBuilder: (BuildContext context, int index) {
          final int i = rows[index];
          final AppTokens t = context.tokens;
          return Pressable(
            onPressed: () => Navigator.of(context).push(
              CupertinoPageRoute<void>(
                builder: (BuildContext context) => _AlbumPage(index: i),
              ),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: t.space16,
                vertical: t.space8,
              ),
              child: Row(
                children: <Widget>[
                  _Art(index: i, size: t.space48, radius: t.radiusInner),
                  SizedBox(width: t.space12),
                  Expanded(
                    child: Text(
                      'Album ${i + 1}',
                      style: TextStyle(
                        fontSize: t.body,
                        fontWeight: t.regular,
                        color: t.colors.label.resolveFrom(context),
                      ),
                    ),
                  ),
                  Icon(
                    CupertinoIcons.chevron_forward,
                    size: t.iconSmall,
                    color: t.colors.secondaryLabel.resolveFrom(context),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// An album: the second page, so the bars morph between the two and the
/// back button lists the pages under it when held.
class _AlbumPage extends StatefulWidget {
  const _AlbumPage({required this.index});

  final int index;

  @override
  State<_AlbumPage> createState() => _AlbumPageState();
}

class _AlbumPageState extends State<_AlbumPage> {
  bool _liked = false;

  /// The art under the bar (the kit's playground's album page).
  static const double _artHeight = 300;

  @override
  Widget build(BuildContext context) {
    final int i = widget.index;
    return SafeGlassPage(
      title: 'Album ${i + 1}',
      onBack: () => Navigator.of(context).pop(),
      actions: <GlassBarItem>[
        GlassBarItem(
          icon: _liked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
          semanticLabel: 'Love',
          onPressed: () => setState(() => _liked = !_liked),
        ),
        GlassBarItem(
          icon: CupertinoIcons.share,
          semanticLabel: 'Share',
          onPressed: () {},
        ),
      ],
      toolbar: <GlassBarItem>[
        GlassBarItem(
          icon: CupertinoIcons.shuffle,
          semanticLabel: 'Shuffle',
          onPressed: () {},
        ),
        const GlassBarItem.space(),
        GlassBarItem(label: 'Play', prominent: true, onPressed: () {}),
      ],
      child: Builder(
        builder: (BuildContext context) {
          final AppTokens t = context.tokens;
          final EdgeInsets pad = MediaQuery.paddingOf(context);
          return ListView.builder(
            // The art runs under the navigation bar.
            padding: EdgeInsets.only(bottom: pad.bottom + t.space24),
            itemCount: 13,
            itemBuilder: (BuildContext context, int index) {
              if (index == 0) {
                return SizedBox(
                  height: _artHeight,
                  child: _Art(index: i, size: null),
                );
              }
              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: t.space16,
                  vertical: t.space12,
                ),
                child: Text(
                  '$index.  Track $index',
                  style: TextStyle(
                    fontSize: t.body,
                    fontWeight: t.regular,
                    color: t.colors.label.resolveFrom(context),
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// A place's page: its photo under the navigation bar, glass chips over it,
/// a share action sheet, a menu and a toolbar (the kit's showcase's
/// `PlacePage`).
class _PlacePage extends StatefulWidget {
  const _PlacePage();

  @override
  State<_PlacePage> createState() => _PlacePageState();
}

class _PlacePageState extends State<_PlacePage> {
  bool _saved = false;

  /// The photo under the bar (the kit's showcase's place page).
  static const double _photoHeight = 380;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return SafeGlassPage(
      title: 'Norwegian Fjords',
      onBack: () => Navigator.of(context).pop(),
      actions: <GlassBarItem>[
        GlassBarItem(
          icon: CupertinoIcons.share,
          semanticLabel: 'Share',
          onPressed: () => showGlassActionSheet(
            context: context,
            title: 'Share Norwegian Fjords',
            actions: const <GlassAlertAction>[
              GlassAlertAction(label: 'Messages'),
              GlassAlertAction(label: 'Mail'),
              GlassAlertAction(label: 'Copy Link'),
              GlassAlertAction(label: 'Cancel', cancel: true),
            ],
          ),
        ),
        GlassBarItem(
          icon: CupertinoIcons.ellipsis,
          semanticLabel: 'More',
          menu: <GlassMenuItem>[
            GlassMenuItem(
              label: 'Add to Trip',
              icon: CupertinoIcons.add,
              onPressed: () {},
            ),
            GlassMenuItem(
              label: 'Directions',
              icon: CupertinoIcons.location_fill,
              onPressed: () {},
            ),
            const GlassMenuItem.divider(),
            GlassMenuItem(
              label: 'Report a Problem',
              icon: CupertinoIcons.exclamationmark_bubble,
              onPressed: () {},
            ),
          ],
        ),
      ],
      toolbar: <GlassBarItem>[
        GlassBarItem(
          icon: _saved ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
          semanticLabel: 'Save',
          onPressed: () => setState(() => _saved = !_saved),
        ),
        GlassBarItem(
          icon: CupertinoIcons.map,
          semanticLabel: 'Map',
          onPressed: () {},
        ),
        const GlassBarItem.space(),
        GlassBarItem(
          label: 'Book',
          prominent: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      child: Builder(
        builder: (BuildContext context) {
          final EdgeInsets pad = MediaQuery.paddingOf(context);
          return ListView.builder(
            scrollCacheExtent: const ScrollCacheExtent.pixels(0),
            padding: EdgeInsets.only(bottom: pad.bottom + t.space24),
            // Glass is painted where it scrolls to (see
            // ScrollRepaintBoundary).
            addRepaintBoundaries: false,
            itemCount: 2,
            itemBuilder: (BuildContext context, int index) {
              if (index == 0) {
                // The kit's showcase's place page: the photo under the bar,
                // glass chips along its bottom.
                return ScrollRepaintBoundary.wrapOne(
                  SizedBox(
                    height: _photoHeight,
                    child: Stack(
                      children: <Widget>[
                        const Positioned.fill(
                          child: SafeGlassBackdrop(
                            child: Photo(
                              'fjords',
                              semanticLabel: 'Norwegian Fjords',
                            ),
                          ),
                        ),
                        PositionedDirectional(
                          start: t.space16,
                          end: t.space16,
                          bottom: t.space16,
                          child: Wrap(
                            spacing: t.space8,
                            runSpacing: t.space8,
                            children: const <Widget>[
                              _Chip(
                                icon: CupertinoIcons.sun_max_fill,
                                text: '14°',
                              ),
                              _Chip(
                                icon: CupertinoIcons.calendar,
                                text: '6 days',
                              ),
                              _Chip(
                                icon: CupertinoIcons.airplane,
                                text: 'from \$1290',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return ScrollRepaintBoundary.wrapOne(
                PlainItem(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      pad.left + t.space16,
                      t.space24,
                      pad.right + t.space16,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Norwegian Fjords',
                          style: TextStyle(
                            fontSize: t.title,
                            fontWeight: t.emphasis,
                            color: t.colors.label.resolveFrom(context),
                          ),
                        ),
                        Text(
                          'Norway',
                          style: TextStyle(
                            fontSize: t.body,
                            fontWeight: t.regular,
                            color: t.colors.secondaryLabel.resolveFrom(context),
                          ),
                        ),
                        SizedBox(height: t.space16),
                        Text(
                          'Sheer granite cliffs over deep blue water, a ferry '
                          'ride from Stavanger. Hike to the edge at sunrise, '
                          'before the boats arrive.',
                          style: TextStyle(
                            fontSize: t.body,
                            fontWeight: t.regular,
                            color: t.colors.label.resolveFrom(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// A capsule of small glass with an icon and a short text.
class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Glass(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: t.space12,
          vertical: t.space8,
        ),
        child: GlassLabel(text, icon: icon),
      ),
    );
  }
}

/// An album's art: a two-color gradient (the kit's playground's colors).
class _Art extends StatelessWidget {
  const _Art({required this.index, required this.size, this.radius = 0});

  final int index;
  final double? size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final double hue = (index * 47) % 360 * 1.0;
    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            HSVColor.fromAHSV(1, hue, 0.6, 0.95).toColor(),
            HSVColor.fromAHSV(1, (hue + 60) % 360, 0.9, 0.55).toColor(),
          ],
        ),
      ),
    );
  }
}
