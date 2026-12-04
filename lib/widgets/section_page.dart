// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../settings/app_settings.dart';
import 'art.dart';
import 'scroll_repaint.dart';

/// A section of the showcase: the kit's `GlassPage` (a navigation bar of
/// glass, and a toolbar when given one) over the app's gradient layer, with
/// [children] scrolling under the bars, as the kit's showcase pages do.
class SectionPage extends StatelessWidget {
  const SectionPage({
    super.key,
    required this.title,
    this.largeTitle = false,
    this.onBack,
    this.actions = const <GlassBarItem>[],
    this.toolbar = const <GlassBarItem>[],
    required this.children,
  });

  final String title;
  final bool largeTitle;
  final VoidCallback? onBack;
  final List<GlassBarItem> actions;
  final List<GlassBarItem> toolbar;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final AppSettings s = AppScope.of(context);
    return GlassPage(
      title: title,
      largeTitle: largeTitle,
      onBack: onBack,
      actions: actions,
      toolbar: toolbar,
      // Clear, so the app's one gradient layer (behind the tab scaffold)
      // shows through; the kit's default background when it is off.
      backgroundColor: s.pageBackground(
              CupertinoTheme.of(context).scaffoldBackgroundColor,
            ),
      child: Builder(
        builder: (BuildContext context) {
          final EdgeInsets pad = MediaQuery.paddingOf(context);
          return ListView(
            key: PageStorageKey<String>(title),
            // The showcase's pages: 16pt at the sides, 4pt under the bar,
            // 24pt past the end (`showcase/home.dart`, `explore.dart`,
            // `plan.dart`); plus the side insets, for landscape.
            padding: EdgeInsets.fromLTRB(
              pad.left + 16,
              pad.top + 4,
              pad.right + 16,
              pad.bottom + 24,
            ),
            // Glass is painted where it scrolls to (see
            // ScrollRepaintBoundary).
            addRepaintBoundaries: false,
            children: ScrollRepaintBoundary.wrap(children),
          );
        },
      ),
    );
  }
}

/// Rich content for glass to float over: a [photo] filling the stage, with
/// [child] laid over it. The glass is a sibling painted after the photo,
/// never inside its clip (the kit: paint glass after what it floats over).
///
/// [height] is the stage's height when [child] fits in it (landscape); a
/// taller child (stacked in portrait) makes the stage grow to hold it.
class Stage extends StatelessWidget {
  const Stage({
    super.key,
    required this.photo,
    required this.height,
    this.padding = const EdgeInsets.all(16),
    this.alignment = Alignment.center,
    required this.child,
  });

  final String photo;
  final double height;
  final EdgeInsets padding;
  final AlignmentGeometry alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: Stack(
        alignment: alignment,
        children: <Widget>[
          Positioned.fill(child: Photo(photo, radius: 28)),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Glass configured by the Settings section (style, tint, light or dark,
/// interactive), so a change there shows at once on every section.
class TunedGlass extends StatelessWidget {
  const TunedGlass({super.key, this.radius, this.child});

  final double? radius;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final AppSettings s = AppScope.of(context);
    return Glass(
      style: s.glassStyle,
      tint: s.glassTint,
      brightness: s.glassBrightness,
      interactive: s.glassInteractive,
      radius: radius,
      child: child,
    );
  }
}

/// A panel of large glass (as the kit's showcase's home panels), tuned by
/// Settings.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TunedGlass(
      radius: 28,
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}

/// A grouped section, as iOS's Settings: a plain panel, no glass. The kit's
/// showcase puts its date pickers, its notes field and its settings-like
/// rows in this (example/lib/showcase/plan.dart, `_Group`): the system's
/// secondary grouped background, Apple's continuous corners at 26pt, and a
/// separator between rows, inset 16pt.
class Group extends StatelessWidget {
  const Group({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final Color line = CupertinoColors.separator.resolveFrom(context);
    return Container(
      decoration: ShapeDecoration(
        color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
          context,
        ),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(26),
        ),
      ),
      child: Column(
        children: <Widget>[
          for (var i = 0; i < children.length; i++) ...<Widget>[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.only(left: 16),
                child: Container(height: 0.5, color: line),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Two widgets side by side when there is the width (landscape), one
/// above the other when there isn't (portrait).
class Columns extends StatelessWidget {
  const Columns({super.key, required this.children, this.gap = 16});

  /// Narrower than this, the children stack.
  static const double sideBySide = 640;

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth < sideBySide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (var i = 0; i < children.length; i++) ...<Widget>[
                if (i > 0) SizedBox(height: gap),
                children[i],
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (var i = 0; i < children.length; i++) ...<Widget>[
              if (i > 0) SizedBox(width: gap),
              Expanded(child: children[i]),
            ],
          ],
        );
      },
    );
  }
}
