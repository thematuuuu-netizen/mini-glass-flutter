// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../debug/rebuild_counter.dart';
import '../design/tokens.dart';
import '../widgets/pressable.dart';
import '../widgets/section_page.dart';

/// Presentations: `showGlassSheet` (detents medium, large and
/// `GlassSheetDetent.height`; glass below the large detent, opaque at it),
/// `showGlassAlert` (two actions side by side, more stacked, text fields;
/// completes with the action chosen), `showGlassActionSheet` (like an alert
/// without a source, a popover by its source with one) and
/// `showGlassPopover` (beside its source, sized to its content). Usage as
/// in the kit's README and its showcase's Plan tab (glass buttons over the
/// backdrop open them; their results land in a plain row).
///
/// ```text
/// compact                            regular
/// Sheets & Alerts                    Sheets & Alerts
/// RESULT                             RESULT
/// [(i) Open something: ...       ]   [(i) Open something: its result ...]
/// SHEETS                             SHEETS              ALERTS
/// (Medium + large)(Large only)       (Medium + large)    (Two actions)
/// (240pt + large)                    (Large only) ...    (Stacked) ...
/// ALERTS                             ACTION SHEETS       POPOVERS
/// (Two actions)(Stacked)(Text field) (No source)         (Forecast) (Aa)
/// ACTION SHEETS / POPOVERS           (From this button)
/// ```
class SheetsSection extends StatefulWidget {
  const SheetsSection({super.key});

  @override
  State<SheetsSection> createState() => _SheetsSectionState();
}

class _SheetsSectionState extends State<SheetsSection> {
  final ValueNotifier<String> _result = ValueNotifier<String>(
    'Open something: its result shows here.',
  );

  @override
  void dispose() {
    _result.dispose();
    super.dispose();
  }

  void _report(String what) {
    if (mounted) _result.value = what;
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
    final _DeferredDisposeTextController name = _DeferredDisposeTextController(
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
    name.disposeWhenUnbound();
  }

  Future<void> _signInAlert() async {
    final _DeferredDisposeTextController email =
        _DeferredDisposeTextController();
    final _DeferredDisposeTextController password =
        _DeferredDisposeTextController();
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
    email.disposeWhenUnbound();
    password.disposeWhenUnbound();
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
    RebuildCounter.record(SheetsSection);
    final AppTokens t = context.tokens;
    Widget wrap(List<Widget> children) => Wrap(
      spacing: t.space8,
      runSpacing: t.space12,
      children: children,
    );
    return SectionPage(
      title: 'Sheets & Alerts',
      slots: <SectionSlot>[
        SectionSlot.single(
          (BuildContext context) => Block(
            caption: 'Result',
            plain: true,
            child: Group(
              children: <Widget>[
                ValueListenableBuilder<String>(
                  valueListenable: _result,
                  builder: (BuildContext context, String result, _) => GroupRow(
                    leading: Icon(
                      CupertinoIcons.info,
                      size: t.iconRow,
                      color: t.colors.secondaryLabel.resolveFrom(context),
                    ),
                    label: result,
                  ),
                ),
              ],
            ),
          ),
        ),
        SectionSlot.pair(
          (BuildContext context) => Block(
            caption: 'Sheets',
            footer: 'Drag between the detents; drag down or tap outside '
                'to close.',
            framed: false,
            child: wrap(<Widget>[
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
            ]),
          ),
          (BuildContext context) => Block(
            caption: 'Alerts',
            footer: 'An alert completes with the action chosen.',
            framed: false,
            child: wrap(<Widget>[
              GlassButton(label: 'Two actions', onPressed: _deleteAlert),
              GlassButton(label: 'Stacked', onPressed: _stackedAlert),
              GlassButton(label: 'Text field', onPressed: _renameAlert),
              GlassButton(label: 'Two fields', onPressed: _signInAlert),
            ]),
          ),
        ),
        SectionSlot.pair(
          (BuildContext context) => Block(
            caption: 'Action sheets',
            footer: 'Without a source it rises from the bottom; from a '
                'button it is a popover.',
            framed: false,
            child: wrap(<Widget>[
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
            ]),
          ),
          (BuildContext context) => Block(
            caption: 'Popovers',
            footer: 'Beside what they point at, sized to their content '
                'or to a size given.',
            framed: false,
            child: wrap(<Widget>[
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
                builder: (BuildContext source) => Semantics(
                  label: 'Text Size',
                  child: GlassButton(
                    icon: CupertinoIcons.textformat,
                    onPressed: () async {
                      final String? size = await showGlassPopover<String>(
                        context: source,
                        size: const Size(220, 150),
                        builder: (BuildContext context) =>
                            const _TextSize(),
                      );
                      _report('Text size: ${size ?? 'unchanged'}');
                    },
                  ),
                ),
              ),
            ]),
          ),
        ),
      ],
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
    final AppTokens t = context.tokens;
    final Color label = t.colors.label.resolveFrom(context);
    final Color secondary = t.colors.secondaryLabel.resolveFrom(context);
    final TextStyle body = TextStyle(
      fontSize: t.body,
      fontWeight: t.regular,
      color: label,
    );
    return SingleChildScrollView(
      padding: EdgeInsets.all(t.space24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Packing List',
            style: TextStyle(
              fontSize: t.title,
              fontWeight: t.emphasis,
              color: label,
            ),
          ),
          Text(
            '${_items.values.where((bool v) => v).length} of '
            '${_items.length} packed',
            style: TextStyle(
              fontSize: t.body,
              fontWeight: t.regular,
              color: secondary,
            ),
          ),
          SizedBox(height: t.space16),
          for (final String item in _items.keys)
            Pressable(
              onPressed: () => setState(() => _items[item] = !_items[item]!),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: t.target),
                child: Row(
                  children: <Widget>[
                    Icon(
                      _items[item]!
                          ? CupertinoIcons.checkmark_circle_fill
                          : CupertinoIcons.circle,
                      size: t.iconCheck,
                      color: _items[item]!
                          ? CupertinoColors.systemBlue.resolveFrom(context)
                          : secondary,
                      semanticLabel: _items[item]! ? 'Packed' : 'Not packed',
                    ),
                    SizedBox(width: t.space12),
                    Expanded(child: Text(item, style: body)),
                  ],
                ),
              ),
            ),
          SizedBox(height: t.space12),
          Row(
            children: <Widget>[
              Expanded(
                child: Text('Remind me the night before', style: body),
              ),
              SizedBox(width: t.space8),
              GlassSwitch(
                value: _remind,
                onChanged: (bool v) => setState(() => _remind = v),
              ),
            ],
          ),
          SizedBox(height: t.space24),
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
    final AppTokens t = context.tokens;
    final Color label = t.colors.label.resolveFrom(context);
    final Color secondary = t.colors.secondaryLabel.resolveFrom(context);
    return Padding(
      padding: EdgeInsets.all(t.space16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Troms\u00f8 this week',
            style: TextStyle(
              fontSize: t.body,
              fontWeight: t.emphasis,
              color: label,
            ),
          ),
          SizedBox(height: t.space12),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (final (String day, IconData icon, int temp) in _days)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: t.space8),
                  child: Column(
                    children: <Widget>[
                      Text(
                        day,
                        style: TextStyle(
                          fontSize: t.caption,
                          fontWeight: t.regular,
                          color: secondary,
                        ),
                      ),
                      SizedBox(height: t.space8),
                      Icon(icon, size: t.iconBadge, color: label),
                      SizedBox(height: t.space8),
                      Text(
                        '$temp°',
                        style: TextStyle(
                          fontSize: t.label,
                          fontWeight: t.regular,
                          color: label,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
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
    final AppTokens t = context.tokens;
    return Padding(
      padding: EdgeInsets.all(t.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Text Size',
            style: TextStyle(
              fontSize: t.body,
              fontWeight: t.emphasis,
              color: t.colors.label.resolveFrom(context),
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

/// Disposes once the dismissing `_GlassAlertRoute` unmounts its
/// `CupertinoTextField` listeners (`reverseTransitionDuration = 300ms`),
/// avoiding `TextEditingController` use-after-dispose right after `pop`.
class _DeferredDisposeTextController extends TextEditingController {
  _DeferredDisposeTextController({super.text});

  bool _disposeWhenUnbound = false;
  bool _isDisposed = false;

  void disposeWhenUnbound() {
    if (_isDisposed) {
      return;
    }
    if (!hasListeners) {
      _isDisposed = true;
      dispose();
      return;
    }
    _disposeWhenUnbound = true;
  }

  @override
  void removeListener(VoidCallback listener) {
    if (_isDisposed) {
      return;
    }
    super.removeListener(listener);
    if (_disposeWhenUnbound && !hasListeners && !_isDisposed) {
      _disposeWhenUnbound = false;
      _isDisposed = true;
      dispose();
    }
  }
}
