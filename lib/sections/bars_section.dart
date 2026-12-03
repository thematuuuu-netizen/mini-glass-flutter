// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../widgets/art.dart';
import '../widgets/scroll_repaint.dart';
import '../widgets/section_page.dart';

/// Part 6 — navigation bars and toolbars: the kit's `GlassPage` (a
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
      children: <Widget>[
        const Caption('Pages with UIKit\u2019s bars · push one'),
        Columns(
          children: <Widget>[
            _Opener(
              photo: 'milky_way',
              title: 'Albums',
              detail: 'Large title, a menu, a toolbar with a prominent item',
              onOpen: () => _push(context, const _AlbumsPage()),
            ),
            _Opener(
              photo: 'aurora',
              title: 'Search',
              detail: 'A search field at the bottom',
              onOpen: () => _push(context, const _AlbumsPage(search: true)),
            ),
            _Opener(
              photo: 'fjords',
              title: 'A place',
              detail: 'Art under the bar, glass chips, a toolbar',
              onOpen: () => _push(context, const _PlacePage()),
            ),
          ],
        ),
        const Caption('How to try it'),
        Stage(
          photo: 'matterhorn',
          height: 170,
          alignment: Alignment.centerLeft,
          child: Glass(
            radius: 28,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const TitleText(
                    'Push, pop, hold',
                    'Open Albums, then an album: the bars morph. Hold the '
                        'back button to list the pages under it.',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'This page\u2019s bar: Sort and Add share one capsule; '
                    '$_sort order; ${_editing ? 'Done is prominent' : 'Edit has its own'}.',
                    style: TextStyle(
                      fontSize: 14,
                      color: CupertinoColors.secondaryLabel.resolveFrom(
                        context,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Opener extends StatelessWidget {
  const _Opener({
    required this.photo,
    required this.title,
    required this.detail,
    required this.onOpen,
  });

  final String photo;
  final String title;
  final String detail;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 190,
      child: Stack(
        children: <Widget>[
          Positioned.fill(child: Photo(photo, radius: 28)),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Glass(
              radius: 22,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
                child: Row(
                  children: <Widget>[
                    Expanded(child: TitleText(title, detail)),
                    GlassButton(
                      icon: CupertinoIcons.chevron_forward,
                      onPressed: onOpen,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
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
  int _added = 0;

  @override
  Widget build(BuildContext context) {
    final List<int> rows = <int>[
      for (var i = 0; i < 40 + _added; i++)
        if ('Album ${i + 1}'.toLowerCase().contains(_query.toLowerCase())) i,
    ];
    return GlassPage(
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
                    onPressed: () {},
                  ),
                ],
              ),
              GlassBarItem(
                icon: CupertinoIcons.add,
                semanticLabel: 'Add',
                onPressed: () => setState(() => _added++),
              ),
            ],
      toolbar: widget.search
          ? const <GlassBarItem>[]
          : <GlassBarItem>[
              GlassBarItem(
                icon: CupertinoIcons.trash,
                semanticLabel: 'Delete',
                onPressed: () {},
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
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).push(
              CupertinoPageRoute<void>(
                builder: (BuildContext context) => _AlbumPage(index: i),
              ),
            ),
            child: Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: <Widget>[
                  _Art(index: i, size: 48, radius: 8),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Album ${i + 1}',
                      style: TextStyle(
                        fontSize: 17,
                        color: CupertinoColors.label.resolveFrom(context),
                      ),
                    ),
                  ),
                  Icon(
                    CupertinoIcons.chevron_forward,
                    size: 18,
                    color: CupertinoColors.tertiaryLabel.resolveFrom(context),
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

  @override
  Widget build(BuildContext context) {
    final int i = widget.index;
    return GlassPage(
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
          final EdgeInsets pad = MediaQuery.paddingOf(context);
          return ListView(
            // The art runs under the navigation bar.
            padding: EdgeInsets.only(bottom: pad.bottom + 24),
            children: <Widget>[
              SizedBox(height: 300, child: _Art(index: i, size: null)),
              for (var t = 1; t <= 12; t++)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Text(
                    '$t.  Track $t',
                    style: TextStyle(
                      fontSize: 17,
                      color: CupertinoColors.label.resolveFrom(context),
                    ),
                  ),
                ),
            ],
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

  @override
  Widget build(BuildContext context) {
    final Color secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return GlassPage(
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
          return ListView(
            padding: EdgeInsets.only(bottom: pad.bottom + 24),
            // Glass is painted where it scrolls to (see
            // ScrollRepaintBoundary).
            addRepaintBoundaries: false,
            children: ScrollRepaintBoundary.wrap(<Widget>[
              const SizedBox(
                height: 380,
                child: Stack(
                  children: <Widget>[
                    Positioned.fill(child: Photo('fjords')),
                    Positioned(
                      left: 16,
                      bottom: 16,
                      child: Row(
                        children: <Widget>[
                          _Chip(icon: CupertinoIcons.sun_max_fill, text: '14°'),
                          SizedBox(width: 8),
                          _Chip(icon: CupertinoIcons.calendar, text: '6 days'),
                          SizedBox(width: 8),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Norwegian Fjords',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                        color: CupertinoColors.label.resolveFrom(context),
                      ),
                    ),
                    Text(
                      'Norway',
                      style: TextStyle(fontSize: 17, color: secondary),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Sheer granite cliffs over deep blue water, a ferry ride '
                      'from Stavanger. Hike to the edge at sunrise, before the '
                      'boats arrive.',
                      style: TextStyle(
                        fontSize: 17,
                        height: 1.35,
                        color: CupertinoColors.label.resolveFrom(context),
                      ),
                    ),
                  ],
                ),
              ),
            ]),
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
    return Glass(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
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
