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
class SearchSection extends StatelessWidget {
  const SearchSection({super.key, required this.query});

  /// The search field's text (the tab bar's search field edits it).
  final TextEditingController query;

  @override
  Widget build(BuildContext context) {
    RebuildCounter.record(SearchSection);
    final AppTokens t = context.tokens;
    final EdgeInsets pad = MediaQuery.paddingOf(context);
    // Straight on the background photo, as it was on the gradient: the
    // showcase's on-colour, not the plain page label.
    final Color title = t.colors.onColor;
    final Color chevron = t.colors.tertiaryLabel.resolveFrom(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: query,
      builder: (BuildContext context, TextEditingValue value, _) {
        final String q = value.text.trim().toLowerCase();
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
            if (found.indexOf(e) == found.indexWhere(
              (_Entry f) => f.section == e.section,
            ))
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
            final List<Widget> blocks = <Widget>[
              Padding(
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
              ),
              for (final String section in sections)
                Block(
                  caption: section,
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
                ),
              if (found.isEmpty)
                Padding(
                  padding: EdgeInsets.only(top: t.space24),
                  child: Text(
                    'Nothing matches \u201c${value.text}\u201d.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: t.body,
                      fontWeight: t.regular,
                      color: Block.captionColor(context),
                    ),
                  ),
                ),
            ];
            final int itemCount = blocks.isEmpty ? 0 : blocks.length * 2 - 1;
            return ListView.builder(
              key: const PageStorageKey<String>('search'),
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
                return blocks[index ~/ 2];
              },
            );
          },
        );
      },
    );
  }
}
