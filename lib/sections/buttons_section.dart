// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../settings/app_settings.dart';
import '../widgets/art.dart';
import '../widgets/section_page.dart';

/// Part 3 — `GlassButton`: a label, an icon or both; glass, prominent and
/// clear; UIKit's four sizes; with a menu. Its label is vibrant: it takes
/// the colors of the glass under it, so no label color is forced here.
/// Usage as in the kit's README, its showcase (studio.dart, explore.dart)
/// and its playground.
class ButtonsSection extends StatefulWidget {
  const ButtonsSection({super.key});

  @override
  State<ButtonsSection> createState() => _ButtonsSectionState();
}

class _ButtonsSectionState extends State<ButtonsSection> {
  bool _liked = true;
  bool _saved = false;
  int _taps = 0;

  static const List<(String, GlassButtonSize)> _sizes =
      <(String, GlassButtonSize)>[
        ('Mini', GlassButtonSize.mini),
        ('Small', GlassButtonSize.small),
        ('Medium', GlassButtonSize.medium),
        ('Large', GlassButtonSize.large),
      ];

  @override
  Widget build(BuildContext context) {
    void tap() => setState(() => _taps++);
    final AppSettings s = AppScope.of(context);
    return SectionPage(
      title: 'Buttons',
      children: <Widget>[
        const Caption('Glass, prominent, clear and tinted'),
        Stage(
          photo: 'matterhorn',
          height: 150,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Wrap(
                spacing: 10,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  GlassButton(label: 'Glass', onPressed: tap),
                  GlassButton(label: 'Prominent', prominent: true, onPressed: tap),
                  GlassButton(
                    label: 'Clear',
                    style: GlassStyle.clear,
                    onPressed: tap,
                  ),
                  GlassButton(
                    label: 'Tinted',
                    prominent: true,
                    tint: const Color(0xFFFF8D28),
                    onPressed: tap,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  GlassButton(icon: CupertinoIcons.add, onPressed: tap),
                  // A touch opens the menu out of the button.
                  GlassButton(
                    label: 'Share',
                    icon: CupertinoIcons.share,
                    menu: <GlassMenuItem>[
                      GlassMenuItem(
                        label: 'Copy',
                        icon: CupertinoIcons.doc_on_doc,
                        onPressed: tap,
                      ),
                      GlassMenuItem(
                        label: 'Messages',
                        icon: CupertinoIcons.chat_bubble,
                        onPressed: tap,
                      ),
                      GlassMenuItem(
                        label: 'Mail',
                        icon: CupertinoIcons.mail,
                        onPressed: tap,
                      ),
                    ],
                  ),
                  GlassButton(
                    icon: _liked
                        ? CupertinoIcons.heart_fill
                        : CupertinoIcons.heart,
                    prominent: true,
                    tint: CupertinoColors.systemPink,
                    onPressed: () => setState(() => _liked = !_liked),
                  ),
                  GlassButton(
                    icon: CupertinoIcons.star_fill,
                    style: GlassStyle.clear,
                    onPressed: tap,
                  ),
                  GlassButton(
                    label: 'Magic',
                    icon: CupertinoIcons.sparkles,
                    prominent: true,
                    style: GlassStyle.clear,
                    onPressed: tap,
                  ),
                ],
              ),
            ],
          ),
        ),
        const Caption("UIKit's four sizes"),
        Stage(
          photo: 'neuschwanstein',
          height: 250,
          alignment: Alignment.centerLeft,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (final (String label, GlassButtonSize size) in _sizes)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Wrap(
                    spacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      GlassButton(label: label, size: size, onPressed: tap),
                      GlassButton(
                        icon: CupertinoIcons.add,
                        size: size,
                        onPressed: tap,
                      ),
                      GlassButton(
                        label: 'Add',
                        icon: CupertinoIcons.add,
                        size: size,
                        onPressed: tap,
                      ),
                      GlassButton(
                        label: 'Prominent',
                        prominent: true,
                        size: size,
                        onPressed: tap,
                      ),
                      GlassButton(
                        label: 'Clear',
                        style: GlassStyle.clear,
                        size: size,
                        onPressed: tap,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const Caption('Vibrant labels · light and dark content'),
        Columns(
          children: <Widget>[
            for (final String photo in const <String>['sunset', 'milky_way'])
              Stage(
                photo: photo,
                height: 110,
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: <Widget>[
                    GlassButton(label: 'Done', onPressed: tap),
                    GlassButton(icon: CupertinoIcons.bell_fill, onPressed: tap),
                    GlassButton(
                      label: 'Share',
                      style: GlassStyle.clear,
                      onPressed: tap,
                    ),
                    // Disabled: no onPressed.
                    const GlassButton(label: 'Disabled'),
                  ],
                ),
              ),
          ],
        ),
        const Caption('On a photo · as the kit\u2019s showcase'),
        SizedBox(
          height: 200,
          child: Stack(
            children: <Widget>[
              const Positioned.fill(child: Photo('fjords', radius: 32)),
              Positioned(
                top: 14,
                right: 14,
                child: GlassButton(
                  icon: _saved ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                  style: GlassStyle.clear,
                  onPressed: () => setState(() => _saved = !_saved),
                ),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Glass(
                  radius: 22,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
                    child: Row(
                      children: <Widget>[
                        const Expanded(
                          child: TitleText(
                            'Norwegian Fjords',
                            'Norway · 6 days · from \$1290',
                          ),
                        ),
                        GlassButton(
                          label: 'Book',
                          prominent: true,
                          size: GlassButtonSize.large,
                          onPressed: tap,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Caption('Tuned in Settings · as the kit\u2019s playground'),
        Stage(
          photo: 'wanaka',
          height: 110,
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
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
                  onPressed: s.buttonsEnabled ? tap : null,
                ),
              Glass(child: Pill('Taps: $_taps')),
            ],
          ),
        ),
      ],
    );
  }
}
