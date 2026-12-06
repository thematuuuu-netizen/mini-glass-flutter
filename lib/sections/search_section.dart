import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';

import '../debug/rebuild_counter.dart';
import '../design/tokens.dart';
import '../widgets/section_page.dart';
import '../widgets/tab_scope.dart';

/// A widget of the kit, and the section that shows it.
class _Entry {
  const _Entry(this.name, this.uikit, this.tab, this.section);

  final String name;
  final String uikit;
  final int tab;
  final String section;
}

const List<_Entry> _entries = <_Entry>[
  _Entry('Glass', 'UIGlassEffect', Tabs.glass, 'Glass'),
  _Entry('GlassGroup', 'UIGlassContainerEffect', Tabs.glass, 'Glass'),
  _Entry('GlassBackdrop · GlassBrightness', 'Adaptive glass', Tabs.glass, 'Glass'),
  _Entry('GlassButton', 'UIButton.Configuration.glass()', Tabs.buttons, 'Buttons'),
  _Entry('GlassSwitch', 'UISwitch', Tabs.controls, 'Controls'),
  _Entry('GlassSlider', 'UISlider', Tabs.controls, 'Controls'),
  _Entry('GlassSegmentedControl', 'UISegmentedControl', Tabs.controls, 'Controls'),
  _Entry('GlassTabScaffold · GlassTab', 'UITabBarController', Tabs.tabBar, 'Tab Bar'),
  _Entry('GlassTabBar · GlassTabItem', 'UITabBar', Tabs.tabBar, 'Tab Bar'),
  _Entry('GlassDecoration · GlassFill', 'Tab bar styling', Tabs.tabBar, 'Tab Bar'),
  _Entry('GlassPage · GlassBarItem', 'UINavigationBar, UIToolbar', Tabs.bars, 'Bars'),
  _Entry('GlassMenuItem', 'UIMenu', Tabs.menus, 'Menus'),
  _Entry('GlassContextMenu', 'UIContextMenuInteraction', Tabs.menus, 'Menus'),
  _Entry('GlassEditMenu', 'UIEditMenuInteraction', Tabs.menus, 'Menus'),
  _Entry('GlassDatePicker', 'UIDatePicker (.compact)', Tabs.date, 'Date'),
  _Entry('showGlassSheet', 'UISheetPresentationController', Tabs.sheets, 'Sheets'),
  _Entry('showGlassAlert', 'UIAlertController (.alert)', Tabs.sheets, 'Sheets'),
  _Entry('showGlassActionSheet', 'UIAlertController (.actionSheet)', Tabs.sheets, 'Sheets'),
  _Entry('showGlassPopover', 'UIPopoverPresentationController', Tabs.sheets, 'Sheets'),
  _Entry('Settings', 'Tune the glass live', Tabs.settings, 'Settings'),
];

/// The search tab's page (the kit's `GlassTab.search` opens into a search
/// field): every widget of the kit, grouped by the section that shows it;
/// a tap opens that section.
///
/// Laid out as the kit's showcase's search page (example/lib/showcase/
/// search.dart): its own large title (the tab has no navigation bar),
/// 12pt under the status bar, then the results; an empty field lists
/// everything, so the page is never blank (skill 15). The results are the
/// app's plain grouped lists, one per section under its caption, 32pt
/// apart, as every other tab.
///
/// ```text
/// Search
/// GLASS
/// [Glass                        >]
/// [UIGlassEffect                 ]
/// [GlassGroup                   >]
/// BUTTONS
/// [GlassButton                  >]
/// ...
/// ```
class SearchSection extends StatefulWidget {
  const SearchSection({super.key, required this.query});

  /// The search field's text (the tab bar's search field edits it).
  final TextEditingController query;

  @override
  State<SearchSection> createState() => _SearchSectionState();
}

class _SearchSectionState extends State<SearchSection> {
  late String _rawText = widget.query.text;
  late String _normalized = _rawText.trim().toLowerCase();

  @override
  void initState() {
    super.initState();
    widget.query.addListener(_onQueryChanged);
  }

  @override
  void didUpdateWidget(SearchSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query) {
      oldWidget.query.removeListener(_onQueryChanged);
      widget.query.addListener(_onQueryChanged);
      _onQueryChanged();
    }
  }

  @override
  void dispose() {
    widget.query.removeListener(_onQueryChanged);
    super.dispose();
  }

  void _onQueryChanged() {
    final String raw = widget.query.text;
    final String norm = raw.trim().toLowerCase();
    // Ignore pure selection / IME composing ticks that leave the query text
    // unchanged.
    if (norm == _normalized && (norm.isNotEmpty || raw == _rawText)) {
      return;
    }
    setState(() {
      _rawText = raw;
      _normalized = norm;
    });
  }

  @override
  Widget build(BuildContext context) {
    RebuildCounter.record(SearchSection);
    final AppTokens t = context.tokens;
    final EdgeInsets pad = MediaQuery.paddingOf(context);
    // Straight on the background photo, as it was on the gradient: the
    // showcase's on-colour, not the plain page label.
    final Color title = t.colors.onColor;
    final Color chevron = t.colors.tertiaryLabel.resolveFrom(context);
    final String q = _normalized;
    final List<_Entry> found = <_Entry>[
      for (final _Entry e in _entries)
        if (q.isEmpty ||
            e.name.toLowerCase().contains(q) ||
            e.uikit.toLowerCase().contains(q) ||
            e.section.toLowerCase().contains(q))
          e,
    ];
    // The sections in the tab bar's order, each with what it found.
    final List<String> sections = <String>[
      for (final _Entry e in found)
        if (found.indexOf(e) ==
            found.indexWhere((_Entry f) => f.section == e.section))
          e.section,
    ];
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // 16pt at the sides, centred past 800pt (skill 09), as every
        // other tab.
        final double side = math.max(
          t.space16,
          (constraints.maxWidth - pad.horizontal - t.contentMaxWidth) / 2,
        );
        // Header + either N lazy section blocks or 1 empty-state message.
        final int blockCount = 1 + (found.isEmpty ? 1 : sections.length);
        final int itemCount = blockCount * 2 - 1;
        return ListView.builder(
          key: const PageStorageKey<String>('search'),
          scrollCacheExtent: const ScrollCacheExtent.pixels(0),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            pad.left + side,
            pad.top + t.space12,
            pad.right + side,
            pad.bottom + t.space24,
          ),
          itemCount: itemCount,
          itemBuilder: (BuildContext context, int index) {
            if (index.isOdd) {
              // The title sits 16pt over the first caption (the kit's
              // search page); the groups are 32pt apart.
              return SizedBox(height: index == 1 ? t.space16 : t.space32);
            }
            final int slot = index ~/ 2;
            if (slot == 0) {
              return Padding(
                padding: EdgeInsetsDirectional.only(start: t.space4),
                child: Semantics(
                  header: true,
                  child: Text(
                    'Search',
                    style: TextStyle(
                      fontSize: t.largeTitle,
                      fontWeight: t.largeTitleWeight,
                      letterSpacing: t.largeTitleTracking,
                      color: title,
                    ),
                  ),
                ),
              );
            }
            if (found.isEmpty) {
              return Padding(
                padding: EdgeInsets.only(top: t.space24),
                child: Text(
                  'Nothing matches \u201c$_rawText\u201d.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: t.body,
                    fontWeight: t.regular,
                    color: Block.captionColor(context),
                  ),
                ),
              );
            }
            final String section = sections[slot - 1];
            return Block(
              caption: section,
              plain: true,
              child: Group(
                children: <Widget>[
                  for (final _Entry e in found)
                    if (e.section == section)
                      GroupRow(
                        key: ValueKey<String>('search-${e.name}'),
                        label: e.name,
                        subtitle: e.uikit,
                        trailing: Icon(
                          CupertinoIcons.chevron_forward,
                          size: t.iconSmall,
                          color: chevron,
                        ),
                        onTap: () => TabScope.of(context).index = e.tab,
                      ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
