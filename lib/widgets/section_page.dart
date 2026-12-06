// The showcase's page and its building blocks, rebuilt on the design tokens
// (`lib/design/tokens.dart`). The layout follows liquidum's own showcase
// (example/lib/showcase): one backdrop for the whole page (here the app's
// background photo) with glass floating over it, captions over groups,
// plain grouped lists for settings-like rows, and photos only as content.
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../debug/rebuild_counter.dart';
import '../design/tokens.dart';
import '../settings/app_settings.dart';
import 'backdrop_keep_alive.dart';
import 'pressable.dart';
import 'scroll_repaint.dart';

/// One responsive entry in a [SectionPage]: either a [single] block, or a
/// [pair] of blocks that sit side by side when the page is wider than 600pt
/// and flatten into two separate lazy sliver items (32pt apart) in portrait
/// so off-fold blocks neither build nor rasterize on tab first-show and
/// detach individually as they scroll off screen.
sealed class SectionSlot {
  const SectionSlot();

  const factory SectionSlot.single(WidgetBuilder builder) = _SingleSlot;

  const factory SectionSlot.pair(
    WidgetBuilder first,
    WidgetBuilder second, {
    bool plain,
  }) = _PairSlot;
}

class _SingleSlot extends SectionSlot {
  const _SingleSlot(this.builder);

  final WidgetBuilder builder;
}

class _PairSlot extends SectionSlot {
  const _PairSlot(this.first, this.second, {this.plain = false});

  final WidgetBuilder first;
  final WidgetBuilder second;
  final bool plain;
}

/// A section of the showcase: the kit's `GlassPage` with a large title (as
/// every page of the kit's showcase), its glass bars over the app's
/// background photo, and [children] (usually [Block]s) scrolling under
/// them.
///
/// Layout (skills 15 and 09): 16pt at the sides (plus the side insets in
/// landscape), 32pt between blocks (twice the 16pt inside one), content
/// never wider than 800pt, centred; the end of the list clears the tab bar
/// and the system bar by the page's own bottom padding (`MediaQuery`,
/// set by the kit for its bars) plus 24pt.
class SectionPage extends StatelessWidget {
  const SectionPage({
    super.key,
    required this.title,
    this.onBack,
    this.actions = const <GlassBarItem>[],
    this.toolbar = const <GlassBarItem>[],
    this.children = const <Widget>[],
    this.itemBuilders,
    this.slots,
  });

  final String title;
  final VoidCallback? onBack;
  final List<GlassBarItem> actions;
  final List<GlassBarItem> toolbar;
  final List<Widget> children;

  /// Optional per-block lazy builders; when supplied, off-fold blocks do not
  /// even construct their widget configurations on tab first-show.
  final List<WidgetBuilder>? itemBuilders;

  /// Optional responsive [SectionSlot]s: pairs sit side by side past 600pt
  /// and split into independent lazy sliver items in portrait.
  final List<SectionSlot>? slots;

  @override
  Widget build(BuildContext context) {
    RebuildCounter.record(SectionPage);
    final AppSettings s = AppScope.of(context);
    final Widget page = SafeGlassPage(
      title: title,
      largeTitle: true,
      onBack: onBack,
      actions: actions,
      toolbar: toolbar,
      // Clear, so the app's background photo (behind the tab scaffold)
      // shows through.
      backgroundColor: s.pageBackground(
        CupertinoTheme.of(context).scaffoldBackgroundColor,
      ),
      child: Builder(
        builder: (BuildContext context) {
          final AppTokens t = context.tokens;
          final EdgeInsets pad = MediaQuery.paddingOf(context);
          return LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double side = math.max(
                t.space16,
                (constraints.maxWidth - pad.horizontal - t.contentMaxWidth) /
                    2,
              );
              Widget item(Widget child) {
                final bool bleed = child is Block && child.bleed;
                final Widget padded = bleed
                    ? child
                    : Padding(
                        padding: EdgeInsets.only(
                          left: pad.left + side,
                          right: pad.right + side,
                        ),
                        child: child,
                      );
                return (child is Block && child.plain) ||
                        (child is Columns && child.plain)
                    ? PlainItem(child: padded)
                    : padded;
              }

              final bool wide = constraints.maxWidth > t.wide;
              final List<SectionSlot>? sectionSlots = slots;
              List<WidgetBuilder>? builders = itemBuilders;
              if (sectionSlots != null) {
                if (wide) {
                  builders = <WidgetBuilder>[
                    for (final SectionSlot slot in sectionSlots)
                      switch (slot) {
                        _SingleSlot(:final WidgetBuilder builder) => builder,
                        _PairSlot(
                          :final WidgetBuilder first,
                          :final WidgetBuilder second,
                          :final bool plain,
                        ) =>
                          (BuildContext context) {
                            final Widget row = Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Expanded(child: first(context)),
                                SizedBox(width: t.space16),
                                Expanded(child: second(context)),
                              ],
                            );
                            return plain ? PlainItem(child: row) : row;
                          },
                      },
                  ];
                } else {
                  // Flatten pairs in order (`first`, then `second`) so each
                  // block is its own lazy ListView item in portrait.
                  final List<WidgetBuilder> flat = <WidgetBuilder>[];
                  for (final SectionSlot slot in sectionSlots) {
                    switch (slot) {
                      case _SingleSlot(:final WidgetBuilder builder):
                        flat.add(builder);
                      case _PairSlot(
                        :final WidgetBuilder first,
                        :final WidgetBuilder second,
                      ):
                        flat
                          ..add(first)
                          ..add(second);
                    }
                  }
                  builders = flat;
                }
              }
              final int blockCount = builders?.length ?? children.length;
              final int itemCount = blockCount == 0 ? 0 : blockCount * 2 - 1;

              return PageInsets(
                start: pad.left + side,
                end: pad.right + side,
                // Place the list beside a page backdrop in the same Stack
                // (liquidum's `glassShareFor` contract): in-page Glass,
                // GlassButton and GlassGroup widgets then sit outside
                // GlassBackdrop.child and share one frostKey + one glassKey
                // instead of two private screen captures per surface.
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    const Positioned.fill(
                      child: SafeGlassBackdrop(child: SizedBox.expand()),
                    ),
                    ListView.builder(
                      key: PageStorageKey<String>(title),
                      // Zero cache extent serves two purposes: (1) tab
                      // first-show only mounts visible viewport items, and
                      // (2) items detach as soon as they leave the visible
                      // viewport so shared `_frostSlot` layers are removed
                      // from `share.frosts` immediately.
                      scrollCacheExtent: const ScrollCacheExtent.pixels(0),
                      // Scrolling means the typing is done (skill 21,
                      // dismiss-keyboard-on-scroll).
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      // The sides are each item's own, so a sideways list can
                      // run to the screen's edges (skill 21, horizontal-list-
                      // padding).
                      padding: EdgeInsets.only(
                        top: pad.top + t.space8,
                        bottom: pad.bottom + t.space24,
                      ),
                      // Glass is painted where it scrolls to (see
                      // ScrollRepaintBoundary).
                      addRepaintBoundaries: false,
                      itemCount: itemCount,
                      itemBuilder: (BuildContext context, int index) {
                        if (index.isOdd) {
                          return RepaintBoundary(
                            child: SizedBox(height: t.space32),
                          );
                        }
                        final Widget child = builders != null
                            ? builders[index ~/ 2](context)
                            : children[index ~/ 2];
                        return ScrollRepaintBoundary.wrapOne(item(child));
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
    // `GlassPage.build` (`liquidum/lib/src/bars/page.dart:892`) calls unscoped
    // `MediaQuery.of(context)` even when `toolbar.isEmpty && !_hasSearch`
    // (where `viewInsets` is unused). Zeroing `viewInsets` above `GlassPage`
    // keeps `MediaQueryData` identical across Android `adjustResize` keyboard
    // frames so `MediaQuery.updateShouldNotify` is false and neither
    // `GlassPage` nor the section's list rebuilds while typing in an Alert.
    return toolbar.isEmpty ? _ZeroViewInsetsMediaQuery(child: page) : page;
  }
}

class _ZeroViewInsetsMediaQuery extends StatelessWidget {
  const _ZeroViewInsetsMediaQuery({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    return MediaQuery(
      data: media.viewInsets == EdgeInsets.zero
          ? media
          : media.copyWith(viewInsets: EdgeInsets.zero),
      child: child,
    );
  }
}

/// The page's side margins (the 16pt, or more on a wide screen, plus the
/// side insets), for a [Block.bleed] child that pads its own content.
class PageInsets extends InheritedWidget {
  const PageInsets({
    super.key,
    required this.start,
    required this.end,
    required super.child,
  });

  final double start;
  final double end;

  /// The margins in [context]: 16pt each side outside a page.
  static EdgeInsets of(BuildContext context) {
    final PageInsets? insets = context
        .dependOnInheritedWidgetOfExactType<PageInsets>();
    final double side = context.tokens.space16;
    return EdgeInsets.only(
      left: insets?.start ?? side,
      right: insets?.end ?? side,
    );
  }

  @override
  bool updateShouldNotify(PageInsets old) =>
      old.start != start || old.end != end;
}

/// One group of a page: a caption over [child], and a footer under it.
///
/// [framed] content (a [Group] or a [Panel]) starts its text 16pt in, and
/// the caption lines up with it (liquidum's showcase `plan.dart`,
/// `_Header`); free glass starts at the edge, and the caption sits 4pt in
/// (liquidum's showcase `studio.dart`, `_Caption`).
///
/// A [plain] block holds no glass and no kit control: the list moves it as
/// it scrolls instead of repainting it (see [ScrollRepaintBoundary.wrap]).
///
/// A [bleed] block, straight in a [SectionPage], spans the screen's width:
/// its caption and footer keep the page's margins, and its [child] (a
/// sideways list) pads itself with [PageInsets.of].
class Block extends StatelessWidget {
  const Block({
    super.key,
    this.caption,
    this.footer,
    this.framed = true,
    this.plain = false,
    this.bleed = false,
    required this.child,
  });

  final String? caption;
  final String? footer;
  final bool framed;
  final bool plain;
  final bool bleed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    RebuildCounter.record(Block);
    final AppTokens t = context.tokens;
    final double inset = framed ? t.space16 : t.space4;
    final EdgeInsets page = bleed ? PageInsets.of(context) : EdgeInsets.zero;
    final String? caption = this.caption;
    final String? footer = this.footer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (caption != null)
          Padding(
            padding: EdgeInsets.only(
              left: page.left + inset,
              right: page.right + inset,
              bottom: t.space8,
            ),
            child: Semantics(
              header: true,
              child: Text(
                caption.toUpperCase(),
                style: TextStyle(
                  fontSize: t.caption,
                  fontWeight: t.emphasis,
                  letterSpacing: t.captionTracking,
                  color: captionColor(context),
                ),
              ),
            ),
          ),
        child,
        if (footer != null)
          Padding(
            padding: EdgeInsets.only(
              left: page.left + inset,
              right: page.right + inset,
              top: t.space8,
            ),
            child: Text(
              footer,
              style: TextStyle(
                fontSize: t.caption,
                fontWeight: t.regular,
                color: captionColor(context),
              ),
            ),
          ),
      ],
    );
  }

  /// Text straight on the page: liquidum's showcase caption white over
  /// its backdrop — here the app's background photo, which is behind every
  /// page as the gradient was (Round 8, Phase B).
  static Color captionColor(BuildContext context) =>
      context.tokens.colors.onGradient;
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

/// A panel of large glass, tuned by Settings: liquidum's showcase panel
/// (`home.dart`, `_Panel`: radius 28, 16pt in).
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    RebuildCounter.record(Panel);
    final AppTokens t = context.tokens;
    return TunedGlass(
      radius: t.radiusPanel,
      child: Padding(padding: EdgeInsets.all(t.space16), child: child),
    );
  }
}

/// A title and a subtitle on large glass or a grouped list (liquidum's
/// showcase `_Title`): 17pt semibold over 15pt secondary, both wrapping.
class PanelTitle extends StatelessWidget {
  const PanelTitle(this.title, {super.key, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final String? subtitle = this.subtitle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          title,
          style: TextStyle(
            fontSize: t.body,
            fontWeight: t.emphasis,
            color: t.colors.label.resolveFrom(context),
          ),
        ),
        if (subtitle != null)
          Text(
            subtitle,
            style: TextStyle(
              fontSize: t.label,
              fontWeight: t.regular,
              color: t.colors.secondaryLabel.resolveFrom(context),
            ),
          ),
      ],
    );
  }
}

/// A plain grouped list, no glass (liquidum's showcase `plan.dart`,
/// `_Group`): the system's secondary grouped background, continuous corners
/// at 26pt, a hairline between rows, inset 16pt.
class Group extends StatelessWidget {
  const Group({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final Color line = t.colors.separator.resolveFrom(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: t.colors.groupFill.resolveFrom(context),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(t.radiusGroup),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < children.length; i++) ...<Widget>[
            if (i > 0)
              Padding(
                padding: EdgeInsetsDirectional.only(start: t.space16),
                child: SizedBox(
                  height: t.hairline,
                  width: double.infinity,
                  child: ColoredBox(color: line),
                ),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// A row of a [Group] (liquidum's showcase `_Row`): a 17pt label (and a
/// 15pt secondary line), wrapping rather than cut off, with [leading]
/// before it and [trailing] at the end; at least 44pt high (skill 10). With
/// [onTap], the whole row takes the tap (skill 21, gesture-detector-hit-
/// area), through the house [Pressable].
class GroupRow extends StatelessWidget {
  const GroupRow({
    super.key,
    required this.label,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
  });

  final String label;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final String? subtitle = this.subtitle;
    final Widget? leading = this.leading;
    final Widget? trailing = this.trailing;
    final Widget row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: t.target),
      child: Padding(
        padding: t.row,
        child: Row(
          children: <Widget>[
            if (leading != null) ...<Widget>[
              leading,
              SizedBox(width: t.space12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: t.body,
                      fontWeight: t.regular,
                      color: t.colors.label.resolveFrom(context),
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: t.label,
                        fontWeight: t.regular,
                        color: t.colors.secondaryLabel.resolveFrom(context),
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...<Widget>[
              SizedBox(width: t.space8),
              trailing,
            ],
          ],
        ),
      ),
    );
    final VoidCallback? onTap = this.onTap;
    if (onTap == null) {
      return row;
    }
    return Pressable(onPressed: onTap, child: row);
  }
}

/// A [GroupRow] with the kit's switch at its end: its label, a line of
/// [detail] under it, and a `GlassSwitch`.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.label,
    required this.detail,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String detail;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GroupRow(
      label: label,
      subtitle: detail,
      trailing: GlassSwitch(value: value, onChanged: onChanged),
    );
  }
}

/// Two widgets side by side when there is the width (skill 09: wider than
/// 600pt), one above the other when there isn't. Each child keeps its own
/// height.
class Columns extends StatelessWidget {
  const Columns({super.key, this.plain = false, required this.children});

  final bool plain;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth <= t.wide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (var i = 0; i < children.length; i++) ...<Widget>[
                if (i > 0) SizedBox(height: t.space32),
                children[i],
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (var i = 0; i < children.length; i++) ...<Widget>[
              if (i > 0) SizedBox(width: t.space16),
              Expanded(child: children[i]),
            ],
          ],
        );
      },
    );
  }

  /// Whether a page of this width lays [Columns] side by side.
  static bool isWide(BuildContext context, double width) =>
      width > context.tokens.wide;
}
