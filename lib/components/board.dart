import 'package:flutter/material.dart';
import 'package:chess/model/game.dart';
import "package:chess/model/pieces.dart";
import "package:chess/model/chess_board.dart";
import "piece.dart";
import "game.dart";
import "package:chess/config/game_theme.dart";
import "dart:math";

part "square.dart";

class BoardWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AspectRatio(
        aspectRatio: 1 / 1,
        child: /* SizedBox(
           height: MediaQuery.of(context).size()
            child:  */
            GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 64,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 8),
                itemBuilder: (context, index) {
                  return SquareWidget.fromSquareNumber(
                      GameWidget.of(context)!.game.board, index);
                  // GameWidget.of(context)!.squareWidgets[squareWidget.square] = squareWidget;
                  // return squareWidget;
                }));
  }
}
