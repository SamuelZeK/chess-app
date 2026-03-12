import "package:chess/model/chess_board.dart";
import 'package:flutter/material.dart';
import "package:chess/model/pieces.dart";
import "package:chess/config/game_theme.dart";

class PieceWidget extends StatelessWidget {
  final Piece piece;
  final GameTheme gameTheme;
  const PieceWidget({required this.piece, required this.gameTheme, super.key});
  @override
  Widget build(BuildContext context) => Image.asset(gameTheme.piece(piece));
}

class PieceTypeWidget extends StatelessWidget {
  final PieceType pieceType;
  final PieceColor pieceColor;
  final GameTheme gameTheme;
  const PieceTypeWidget(
      {required this.pieceType,
      required this.pieceColor,
      required this.gameTheme,
      super.key});
  @override
  Widget build(BuildContext context) => Container(
      color: Colors.amber,
      height: MediaQuery.of(context).size.width / 8,
      width: MediaQuery.of(context).size.width / 8,
      child: Image.asset(gameTheme.pieceFromType(pieceColor, pieceType)));
}
