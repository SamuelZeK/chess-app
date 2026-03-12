import 'package:flutter/material.dart';
import "game.dart";
import "dart:math";

class GameBarWidget extends StatelessWidget {
  const GameBarWidget({this.rotate = false, super.key});

  final bool rotate;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
        angle: rotate ? pi : 0,
        child: Row(
          children: [
            IconButton(
                onPressed: () {
                  if (GameWidget.of(context)!.locked) return;
                  GameWidget.of(context)!.game.undo();
                  GameWidget.of(context)!.refresh();
                },
                icon: const Icon(Icons.undo)),
            IconButton(
                onPressed: () {
                  if (GameWidget.of(context)!.locked) return;
                  GameWidget.of(context)!.game.redo();
                  GameWidget.of(context)!.refresh();
                },
                icon: const Icon(Icons.redo)),
          ],
        ));
  }
}
