// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';

/// A now-playing control for the tab bar's bottom accessory, as Apple
/// Music's (the kit's playground's `_NowPlaying`).
class NowPlaying extends StatefulWidget {
  const NowPlaying({super.key});

  @override
  State<NowPlaying> createState() => _NowPlayingState();
}

class _NowPlayingState extends State<NowPlaying> {
  bool _playing = false;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                const HSVColor.fromAHSV(1, 282, 0.75, 0.95).toColor(),
                const HSVColor.fromAHSV(1, 342, 0.9, 0.55).toColor(),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        const Text('Late Night Radio'),
        const SizedBox(width: 20),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _playing = !_playing),
          child: Icon(
            _playing ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
          ),
        ),
        const SizedBox(width: 16),
        const Icon(CupertinoIcons.forward_fill),
      ],
    );
  }
}
