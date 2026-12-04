// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../widgets/art.dart';
import '../widgets/section_page.dart';

/// Part 9 — presentations: `showGlassSheet` (detents medium, large and
/// `GlassSheetDetent.height`; glass below the large detent, opaque at it),
/// `showGlassAlert` (two actions side by side, more stacked, text fields;
/// completes with the action chosen), `showGlassActionSheet` (like an alert
/// without a source, a popover by its source with one) and
/// `showGlassPopover` (beside its source, sized to its content). Usage as
/// in the kit's README and its showcase's Plan tab.
class SheetsSection extends StatefulWidget {
  const SheetsSection({super.key});

  @override
  State<SheetsSection> createState() => _SheetsSectionState();
}

class _SheetsSectionState extends State<SheetsSection> {
  String _result = 'Open something: its result shows here.';

  void _report(String what) {
    if (mounted) setState(() => _result = what);
  }

  Future<void> _deleteAlert() async {
    final GlassAlertAction? choice = await showGlassAlert(
      context: context,
      title: 'Delete Photo?',
      message: 'This photo will be deleted from all your devices.',
      actions: const <GlassAlertAction>[
        GlassAlertAction(label: 'Cancel', cancel: true),
        GlassAlertAction(label: 'Delete', destructive: true),
      ],
    );
    _report('Alert: ${choice?.label ?? 'dismissed'}');
  }

  Future<void> _stackedAlert() async {
    final GlassAlertAction? choice = await showGlassAlert(
      context: context,
      title: 'Turn On Notifications?',
      message: 'Three actions stack, the cancel action last.',
      actions: const <GlassAlertAction>[
        GlassAlertAction(label: 'Allow'),
        GlassAlertAction(label: 'Schedule Summary'),
        GlassAlertAction(label: 'Not Now', cancel: true),
      ],
    );
    _report('Alert: ${choice?.label ?? 'dismissed'}');
  }

  Future<void> _renameAlert() async {
    final TextEditingController name = TextEditingController(
      text: 'Late Night Radio',
    );
    final GlassAlertAction? choice = await showGlassAlert(
      context: context,
      title: 'Rename Playlist',
      message: 'Enter a new name for this playlist.',
      textFields: <GlassAlertTextField>[
        GlassAlertTextField(controller: name, placeholder: 'Name'),
      ],
      actions: const <GlassAlertAction>[
        GlassAlertAction(label: 'Cancel', cancel: true),
        GlassAlertAction(label: 'Save'),
      ],
    );
    _report(
      choice?.label == 'Save'
          ? 'Renamed to \u201c${name.text}\u201d'
          : 'Rename: ${choice?.label ?? 'dismissed'}',
    );
    name.dispose();
  }

  Future<void> _signInAlert() async {
    final TextEditingController email = TextEditingController();
    final TextEditingController password = TextEditingController();
    final GlassAlertAction? choice = await showGlassAlert(
      context: context,
      title: 'Sign In',
      textFields: <GlassAlertTextField>[
        GlassAlertTextField(
          controller: email,
          placeholder: 'Email',
          keyboardType: TextInputType.emailAddress,
        ),
        GlassAlertTextField(
          controller: password,
          placeholder: 'Password',
          obscureText: true,
        ),
      ],
      actions: const <GlassAlertAction>[
        GlassAlertAction(label: 'Cancel', cancel: true),
        GlassAlertAction(label: 'Sign In'),
      ],
    );
    _report(
      choice?.label == 'Sign In'
          ? 'Signed in as ${email.text.isEmpty ? '(no email)' : email.text}'
          : 'Sign in: ${choice?.label ?? 'dismissed'}',
    );
    email.dispose();
    password.dispose();
  }

  Future<void> _actionSheet({BuildContext? source}) async {
    final GlassAlertAction? choice = await showGlassActionSheet(
      context: context,
      source: source,
      title: 'Share Trip',
      message: 'Norwegian Fjords · Feb 12 \u2013 19',
      actions: const <GlassAlertAction>[
        GlassAlertAction(label: 'Messages'),
        GlassAlertAction(label: 'Mail'),
        GlassAlertAction(label: 'Copy Link'),
        GlassAlertAction(label: 'Remove Trip', destructive: true),
        GlassAlertAction(label: 'Cancel', cancel: true),
      ],
    );
    _report(
      'Action sheet${source == null ? '' : ' (popover)'}: '
      '${choice?.label ?? 'dismissed'}',
    );
  }

  Future<void> _sheet(List<GlassSheetDetent> detents, String name) async {
    await showGlassSheet<void>(
      context: context,
      detents: detents,
      builder: (BuildContext context) => const _PackingList(),
    );
    _report('Sheet ($name) closed');
  }

  @override
  Widget build(BuildContext context) {
    return SectionPage(
      title: 'Sheets & Alerts',
      children: <Widget>[
        Stage(
          photo: 'golden_gate',
          height: 120,
          child: Glass(
            radius: 24,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: GlassLabel(
                _result,
                icon: CupertinoIcons.info,
                wrap: true,
              ),
            ),
          ),
        ),
        Columns(
          children: <Widget>[
            _Group(
              photo: 'aurora',
              caption: 'Sheets · drag between detents, down or outside to close',
              children: <Widget>[
                GlassButton(
                  label: 'Medium + large',
                  icon: CupertinoIcons.rectangle_stack_fill,
                  onPressed: () => _sheet(const <GlassSheetDetent>[
                    GlassSheetDetent.medium,
                    GlassSheetDetent.large,
                  ], 'medium + large'),
                ),
                GlassButton(
                  label: 'Large only',
                  onPressed: () => _sheet(const <GlassSheetDetent>[
                    GlassSheetDetent.large,
                  ], 'large'),
                ),
                GlassButton(
                  label: '240pt + large',
                  onPressed: () => _sheet(const <GlassSheetDetent>[
                    GlassSheetDetent.height(240),
                    GlassSheetDetent.large,
                  ], '240pt + large'),
                ),
              ],
            ),
            _Group(
              photo: 'neuschwanstein',
              caption: 'Alerts · they complete with the action chosen',
              children: <Widget>[
                GlassButton(label: 'Two actions', onPressed: _deleteAlert),
                GlassButton(label: 'Stacked', onPressed: _stackedAlert),
                GlassButton(label: 'Text field', onPressed: _renameAlert),
                GlassButton(label: 'Two fields', onPressed: _signInAlert),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        Columns(
          children: <Widget>[
            _Group(
              photo: 'fjords',
              caption: 'Action sheets · centered, or a popover by its source',
              children: <Widget>[
                GlassButton(
                  label: 'No source',
                  icon: CupertinoIcons.share,
                  onPressed: () => _actionSheet(),
                ),
                // From a source, an action sheet is a popover too.
                Builder(
                  builder: (BuildContext source) => GlassButton(
                    label: 'From this button',
                    icon: CupertinoIcons.share,
                    onPressed: () => _actionSheet(source: source),
                  ),
                ),
              ],
            ),
            _Group(
              photo: 'skye',
              caption: 'Popovers · beside the widget they point at',
              children: <Widget>[
                Builder(
                  builder: (BuildContext source) => GlassButton(
                    label: 'Forecast',
                    icon: CupertinoIcons.cloud_sun_fill,
                    onPressed: () async {
                      await showGlassPopover<void>(
                        context: source,
                        builder: (BuildContext context) => const _Forecast(),
                      );
                      _report('Popover closed');
                    },
                  ),
                ),
                Builder(
                  builder: (BuildContext source) => GlassButton(
                    icon: CupertinoIcons.textformat,
                    onPressed: () async {
                      final String? size = await showGlassPopover<String>(
                        context: source,
                        size: const Size(220, 150),
                        builder: (BuildContext context) => const _TextSize(),
                      );
                      _report('Text size: ${size ?? 'unchanged'}');
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

/// A photo with a caption and a row of buttons over it.
class _Group extends StatelessWidget {
  const _Group({
    required this.photo,
    required this.caption,
    required this.children,
  });

  final String photo;
  final String caption;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // The caption over its buttons, both at the photo's foot, 16pt in:
    // 190pt, or taller when the buttons wrap onto more rows, so the
    // caption and the buttons never cover each other.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 190),
      child: Stack(
        alignment: AlignmentDirectional.bottomStart,
        children: <Widget>[
          Positioned.fill(child: Photo(photo, radius: 28)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  caption,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFFFFFFF),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: children),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A sheet's content (the kit's showcase's packing list).
class _PackingList extends StatefulWidget {
  const _PackingList();

  @override
  State<_PackingList> createState() => _PackingListState();
}

class _PackingListState extends State<_PackingList> {
  final Map<String, bool> _items = <String, bool>{
    'Thermal layers': true,
    'Wool socks': true,
    'Hand warmers': false,
    'Headlamp': false,
    'Camera and tripod': true,
  };
  bool _remind = true;

  @override
  Widget build(BuildContext context) {
    final Color label = CupertinoColors.label.resolveFrom(context);
    final Color secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Packing List',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: label,
            ),
          ),
          Text(
            '${_items.values.where((bool v) => v).length} of '
            '${_items.length} packed',
            style: TextStyle(fontSize: 17, color: secondary),
          ),
          const SizedBox(height: 16),
          for (final String item in _items.keys)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _items[item] = !_items[item]!),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  children: <Widget>[
                    Icon(
                      _items[item]!
                          ? CupertinoIcons.checkmark_circle_fill
                          : CupertinoIcons.circle,
                      size: 26,
                      color: _items[item]!
                          ? CupertinoColors.systemBlue.resolveFrom(context)
                          : secondary,
                    ),
                    const SizedBox(width: 12),
                    Text(item, style: TextStyle(fontSize: 17, color: label)),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Remind me the night before',
                  style: TextStyle(fontSize: 17, color: label),
                ),
              ),
              GlassSwitch(
                value: _remind,
                onChanged: (bool v) => setState(() => _remind = v),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: GlassButton(
              label: 'Done',
              prominent: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    );
  }
}

/// A popover's content, sized to itself (the kit's showcase's forecast).
class _Forecast extends StatelessWidget {
  const _Forecast();

  static const List<(String, IconData, int)> _days = <(String, IconData, int)>[
    ('Fri', CupertinoIcons.moon_stars_fill, -6),
    ('Sat', CupertinoIcons.snow, -4),
    ('Sun', CupertinoIcons.cloud_fill, -3),
    ('Mon', CupertinoIcons.moon_stars_fill, -7),
    ('Tue', CupertinoIcons.sun_max_fill, -2),
  ];

  @override
  Widget build(BuildContext context) {
    final Color label = CupertinoColors.label.resolveFrom(context);
    final Color secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Troms\u00f8 this week',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: label,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (final (String day, IconData icon, int t) in _days)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    children: <Widget>[
                      Text(day, style: TextStyle(fontSize: 13, color: secondary)),
                      const SizedBox(height: 8),
                      Icon(icon, size: 22, color: label),
                      const SizedBox(height: 8),
                      Text('$t°', style: TextStyle(fontSize: 15, color: label)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A popover with a fixed size that completes with a value.
class _TextSize extends StatelessWidget {
  const _TextSize();

  @override
  Widget build(BuildContext context) {
    final Color label = CupertinoColors.label.resolveFrom(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Text Size',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: label,
            ),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              for (final String s in const <String>['Small', 'Medium', 'Large'])
                GlassButton(
                  label: s.substring(0, 1),
                  size: GlassButtonSize.small,
                  onPressed: () => Navigator.of(context).pop(s),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
