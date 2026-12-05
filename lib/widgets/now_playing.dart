// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';

import '../design/tokens.dart';
import 'pressable.dart';

/// A now-playing control for the tab bar's bottom accessory, as Apple
/// Music's (the kit's playground's `_NowPlaying`: 30pt art with 6pt corners,
/// the title, play and next). The kit draws the two symbols bare; here each
/// is a 44pt-high target (skill 10) through the house [Pressable], with a label
/// for screen readers (skill 19), inside the kit's 48pt accessory.
class NowPlaying extends StatefulWidget {
  const NowPlaying({super.key});

  @override
  State<NowPlaying> createState() => _NowPlayingState();
}

class _NowPlayingState extends State<NowPlaying> {
  bool _playing = false;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    Widget button(String label, IconData icon, VoidCallback onPressed) =>
        Pressable(
          key: ValueKey<String>('now-playing-${label.toLowerCase()}'),
          semanticLabel: label,
          onPressed: onPressed,
          // The full 44pt high (skill 10) and the symbol's width plus 8pt
          // each side, so the accessory keeps the kit's width for the
          // title: the symbols stay the kit's 16pt apart.
          child: SizedBox(
            height: t.target,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: t.space8),
              child: Center(child: ExcludeSemantics(child: Icon(icon))),
            ),
          ),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ExcludeSemantics(
          child: Container(
            width: t.nowPlayingArt,
            height: t.nowPlayingArt,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(t.radiusArt),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[t.colors.artFrom, t.colors.artTo],
              ),
            ),
          ),
        ),
        SizedBox(width: t.space8),
        // The kit gives its accessory the bar's width less its circles and
        // 32pt: 185pt in the Tab Bar demo on a 375pt phone, too little for
        // the title on one line beside the art and two 44pt-high buttons.
        // It wraps onto a second line (two lines fit the kit's 48pt) rather
        // than being cut off.
        const Flexible(
          child: Text(
            'Late Night Radio',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        SizedBox(width: t.space4),
        button(
          _playing ? 'Pause' : 'Play',
          _playing ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
          () => setState(() => _playing = !_playing),
        ),
        button(
          'Next',
          CupertinoIcons.forward_fill,
          () => setState(() => _playing = true),
        ),
      ],
    );
  }
}
