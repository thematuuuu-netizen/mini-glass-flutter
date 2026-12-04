// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';

import '../shell.dart';
import '../widgets/art.dart';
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
  _Entry('GlassBackdrop · GlassBrightness', 'adaptive glass', Tabs.glass, 'Glass'),
  _Entry('GlassButton', 'UIButton.Configuration.glass()', Tabs.buttons, 'Buttons'),
  _Entry('GlassSwitch', 'UISwitch', Tabs.controls, 'Controls'),
  _Entry('GlassSlider', 'UISlider', Tabs.controls, 'Controls'),
  _Entry('GlassSegmentedControl', 'UISegmentedControl', Tabs.controls, 'Controls'),
  _Entry('GlassTabScaffold · GlassTab', 'UITabBarController', Tabs.tabBar, 'Tab Bar'),
  _Entry('GlassTabBar · GlassTabItem', 'UITabBar', Tabs.tabBar, 'Tab Bar'),
  _Entry('GlassDecoration · GlassFill', 'tab bar styling', Tabs.tabBar, 'Tab Bar'),
  _Entry('GlassPage · GlassBarItem', 'UINavigationBar, UIToolbar', Tabs.bars, 'Bars'),
  _Entry('GlassMenuItem', 'UIMenu', Tabs.menus, 'Menus'),
  _Entry('GlassContextMenu', 'UIContextMenuInteraction', Tabs.menus, 'Menus'),
  _Entry('GlassEditMenu', 'UIEditMenuInteraction', Tabs.menus, 'Menus'),
  _Entry('GlassDatePicker', 'UIDatePicker (.compact)', Tabs.date, 'Date'),
  _Entry('showGlassSheet', 'UISheetPresentationController', Tabs.sheets, 'Sheets'),
  _Entry('showGlassAlert', 'UIAlertController (.alert)', Tabs.sheets, 'Sheets'),
  _Entry('showGlassActionSheet', 'UIAlertController (.actionSheet)', Tabs.sheets, 'Sheets'),
  _Entry('showGlassPopover', 'UIPopoverPresentationController', Tabs.sheets, 'Sheets'),
  _Entry('Settings', 'tune the glass live', Tabs.settings, 'Settings'),
];

/// The search tab's page (the kit's `GlassTab.search` opens into a search
/// field): every widget of the kit, and the section that shows it.
class SearchSection extends StatelessWidget {
  const SearchSection({super.key, required this.query});

  /// The search field's text (the tab bar's search field edits it).
  final TextEditingController query;

  @override
  Widget build(BuildContext context) {
    final EdgeInsets pad = MediaQuery.paddingOf(context);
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
        // The kit's showcase's search page (example/lib/showcase/
        // search.dart): its own padding (12pt under the bar, 20pt past the
        // end), a large title, and plain rows, no glass. The text is white,
        // as this app's titles and captions over its gradient.
        return ListView(
          key: const PageStorageKey<String>('search'),
          padding: EdgeInsets.fromLTRB(
            pad.left + 16,
            pad.top + 12,
            pad.right + 16,
            pad.bottom + 20,
          ),
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 16),
              child: Text(
                'Search',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                  color: Color(0xFFFFFFFF),
                ),
              ),
            ),
            const Caption('Every widget in the kit'),
            for (final _Entry e in found)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => TabScope.of(context).index = e.tab,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              e.name,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFFFFFFF),
                              ),
                            ),
                            Text(
                              '${e.uikit} · ${e.section}',
                              style: const TextStyle(
                                fontSize: 15,
                                color: Color(0xCCFFFFFF),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        CupertinoIcons.chevron_forward,
                        size: 18,
                        color: Color(0xCCFFFFFF),
                      ),
                    ],
                  ),
                ),
              ),
            if (found.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Center(
                  child: Text(
                    'Nothing matches \u201c${value.text}\u201d.',
                    style: const TextStyle(
                      fontSize: 17,
                      color: Color(0xCCFFFFFF),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
