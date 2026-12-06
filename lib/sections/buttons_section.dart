// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../debug/rebuild_counter.dart';
import '../design/tokens.dart';
import '../settings/app_settings.dart';
import '../widgets/art.dart';
import '../widgets/section_page.dart';

/// `GlassButton`: a label, an icon or both; glass, prominent and clear;
/// UIKit's four sizes; with a menu; disabled. Its label is vibrant: it
/// takes the colours of the glass under it, so no label colour is forced
/// here. Laid out as the kit's showcase lays out its buttons (studio.dart:
/// captions over wraps of buttons on one backdrop) and its featured card
/// (explore.dart).
///
/// ```text
/// compact                          regular
/// Buttons                          Buttons
/// STYLES                           STYLES             WITH ICONS
/// (Glass)(Prominent)(Clear)(Tint)  (Glass)(Prom)...   (+)(Share v)(<3)...
/// WITH ICONS                       SIZES              STATES
/// (+)(Share v)(<3)(*)(Magic)       (Mini)(Small)...   (Done)(bell)...
/// SIZES                            ON A PHOTO
/// (Mini)(Small)(Medium)(Large)     [photo  (<3) / [Norwegian Fjords (Book)]]
/// STATES                           TUNED IN SETTINGS
/// (Done)(bell)(Share)(Disabled)    (Button)(+)(Add)(Prominent)(<3)(Taps: 0)
/// ON A PHOTO / TUNED IN SETTINGS
/// ```
class ButtonsSection extends StatefulWidget {
  const ButtonsSection({super.key});

  @override
  State<ButtonsSection> createState() => _ButtonsSectionState();
}

class _ButtonsSectionState extends State<ButtonsSection> {
  final ValueNotifier<bool> _liked = ValueNotifier<bool>(true);
  final ValueNotifier<bool> _saved = ValueNotifier<bool>(false);
  final ValueNotifier<int> _taps = ValueNotifier<int>(0);

  static const List<(String, GlassButtonSize)> _sizes =
      <(String, GlassButtonSize)>[
        ('Mini', GlassButtonSize.mini),
        ('Small', GlassButtonSize.small),
        ('Medium', GlassButtonSize.medium),
        ('Large', GlassButtonSize.large),
      ];

  @override
  void dispose() {
    _liked.dispose();
    _saved.dispose();
    _taps.dispose();
    super.dispose();
  }

  void _tap() {
    // The glass-button tap window (Fix Prompt 9, A11): each tap is its
    // own run — label + the widget types it rebuilt, counted by cost.
    RebuildCounter.pulse('tap glass button');
    _taps.value++;
  }

  @override
  Widget build(BuildContext context) {
    RebuildCounter.record(ButtonsSection);
    final AppTokens t = context.tokens;

    // The kit's showcase's wraps of buttons (studio.dart): 10 by 12 there,
    // the grid's 8 by 12 here.
    Widget wrap(List<Widget> children) => Wrap(
      spacing: t.space8,
      runSpacing: t.space12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    );

    return SectionPage(
      title: 'Buttons',
      slots: <SectionSlot>[
        SectionSlot.pair(
          (BuildContext context) => Block(
            caption: 'Styles',
            framed: false,
            child: wrap(<Widget>[
              GlassButton(label: 'Glass', onPressed: _tap),
              GlassButton(
                label: 'Prominent',
                prominent: true,
                onPressed: _tap,
              ),
              GlassButton(
                label: 'Clear',
                style: GlassStyle.clear,
                onPressed: _tap,
              ),
              GlassButton(
                label: 'Tinted',
                prominent: true,
                tint: t.colors.orange,
                onPressed: _tap,
              ),
            ]),
          ),
          (BuildContext context) => Block(
            caption: 'With icons',
            footer: 'Share opens its menu out of the button.',
            framed: false,
            child: wrap(<Widget>[
              GlassButton(icon: CupertinoIcons.add, onPressed: _tap),
              GlassButton(
                label: 'Share',
                icon: CupertinoIcons.share,
                menu: <GlassMenuItem>[
                  GlassMenuItem(
                    label: 'Copy',
                    icon: CupertinoIcons.doc_on_doc,
                    onPressed: _tap,
                  ),
                  GlassMenuItem(
                    label: 'Messages',
                    icon: CupertinoIcons.chat_bubble,
                    onPressed: _tap,
                  ),
                  GlassMenuItem(
                    label: 'Mail',
                    icon: CupertinoIcons.mail,
                    onPressed: _tap,
                  ),
                ],
              ),
              ValueListenableBuilder<bool>(
                valueListenable: _liked,
                builder: (BuildContext context, bool liked, _) => GlassButton(
                  icon: liked
                      ? CupertinoIcons.heart_fill
                      : CupertinoIcons.heart,
                  prominent: true,
                  tint: CupertinoColors.systemPink,
                  onPressed: () => _liked.value = !liked,
                ),
              ),
              GlassButton(
                icon: CupertinoIcons.star_fill,
                style: GlassStyle.clear,
                onPressed: _tap,
              ),
              GlassButton(
                label: 'Magic',
                icon: CupertinoIcons.sparkles,
                prominent: true,
                style: GlassStyle.clear,
                onPressed: _tap,
              ),
            ]),
          ),
        ),
        SectionSlot.pair(
          (BuildContext context) => Block(
            caption: 'Sizes',
            footer: "UIKit's four button sizes.",
            framed: false,
            child: wrap(<Widget>[
              for (final (String label, GlassButtonSize size) in _sizes)
                GlassButton(label: label, size: size, onPressed: _tap),
            ]),
          ),
          (BuildContext context) => Block(
            caption: 'States',
            footer: 'Disabled has no action: the kit dims it.',
            framed: false,
            child: wrap(<Widget>[
              GlassButton(label: 'Done', onPressed: _tap),
              GlassButton(icon: CupertinoIcons.bell_fill, onPressed: _tap),
              GlassButton(
                label: 'Share',
                style: GlassStyle.clear,
                onPressed: _tap,
              ),
              const GlassButton(label: 'Disabled'),
            ]),
          ),
        ),
        SectionSlot.single(
          (BuildContext context) => Block(
            caption: 'On a photo',
            footer: 'Vibrant labels take the colours of the glass under '
                'them, light or dark with the photo.',
            framed: false,
            child: ValueListenableBuilder<bool>(
              valueListenable: _saved,
              builder: (BuildContext context, bool saved, _) => FeaturedPhoto(
                photo: 'fjords',
                title: 'Norwegian Fjords',
                subtitle: 'Norway · 6 days · from \$1290',
                saved: saved,
                onSave: () => _saved.value = !saved,
                action: 'Book',
                onAction: _tap,
              ),
            ),
          ),
        ),
        SectionSlot.single((BuildContext context) {
          final AppSettings s = AppScope.of(context);
          return Block(
            caption: 'Tuned in Settings',
            footer: 'Style, size, tint and on or off come from Settings, '
                'as in the kit\u2019s playground.',
            framed: false,
            child: wrap(<Widget>[
              for (final (String? label, IconData? icon, bool prominent)
                  in const <(String?, IconData?, bool)>[
                    ('Button', null, false),
                    (null, CupertinoIcons.add, false),
                    ('Add', CupertinoIcons.add, false),
                    ('Prominent', null, true),
                    (null, CupertinoIcons.heart_fill, true),
                  ])
                GlassButton(
                  label: label,
                  icon: icon,
                  prominent: prominent,
                  style: s.buttonStyle,
                  size: s.buttonSize,
                  tint: s.buttonTint,
                  onPressed: s.buttonsEnabled ? _tap : null,
                ),
              ValueListenableBuilder<int>(
                valueListenable: _taps,
                builder: (BuildContext context, int taps, _) =>
                    Glass(child: Pill('Taps: $taps')),
              ),
            ]),
          );
        }),
      ],
    );
  }
}
