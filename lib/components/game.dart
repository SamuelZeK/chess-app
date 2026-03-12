import 'package:flutter/material.dart';
import 'package:chess/model/game.dart';
import "package:chess/model/pieces.dart";
import "package:chess/model/chess_board.dart";
import "package:chess/config/game_theme.dart";
import "board.dart";
import "game_bar.dart";
import "dart:async";

class GameWidget extends StatefulWidget {
  final Game game;
  final GameTheme gameTheme;
  // final Widget child;

  const GameWidget(
      {super.key, required this.game, this.gameTheme = const GameTheme()});

  @override
  State<GameWidget> createState() => GameWidgetState();

  static GameWidgetState? of(BuildContext context) {
    final GameWidgetState? result =
        context.findAncestorStateOfType<GameWidgetState>();
    if (result != null) {
      return result;
    }
    return null;
  }
}

class GameWidgetState extends State<GameWidget> {
  late Game game;
  late GameTheme gameTheme;
  bool gameEnded = false;
  final Map<Square, SquareWidgetState> squareWidgets = {};
  final List<SquareWidgetState> activeSquareWidgets = [];
  final List<SquareWidgetState> captDestSquareWidgets = [];
  final List<SquareWidgetState> moveDestSquareWidgets = [];
  final List<SquareWidgetState> inactiveSquareWidgets = [];
  bool locked = false;

  // SquareWidget? getSquareWidget(Square square) {
  //   for (SquareWidget squareWidget in squareWidgets) {
  //     if (squareWidget.square == square) return squareWidget;
  //   }
  //   return null;
  // }

  @override
  void initState() {
    super.initState();
    game = widget.game;
    gameTheme = widget.gameTheme;
  }

  void refresh() {
    print("Number of squareWidgets ${squareWidgets.length}");
    for (SquareWidgetState squareWidgetState in squareWidgets.values) {
      squareWidgetState.refresh();
    }
  }

  void undo() {
    if (game.isDraw() || game.isCheckmate()) {
      gameEnded = false;
    }
    game.undo();
    refresh();
  }

  void redo() {
    if (game.isDraw() || game.isCheckmate()) {
      return;
    }
    game.redo();
    refresh();
  }

  void refreshMover(Move move) {
    locked = true;
    for (SquareWidgetState squareWidget in squareWidgets.values) {
      if (squareWidget.pieceWidget != null &&
          squareWidget.pieceWidget!.piece == move.mover) continue;
      squareWidget.status = SquareWidgetStatus.neutral;
    }
  }

  void haltExcept(Move move) {
    locked = true;
    for (SquareWidgetState squareWidget in squareWidgets.values) {
      if (squareWidget.pieceWidget != null &&
          squareWidget.pieceWidget!.piece == move.mover) continue;
      squareWidget.status = SquareWidgetStatus.neutral;
    }
  }

  Future<void> move(Move move) async {
    await game.move(move);
    // bool loop = true;
    // haltExcept(move);
    // var moveFunction = () async {
    //   game.move(move).then((data) {
    //     print("Loop false");
    //     loop = false;
    //   });
    // };
    // var loopFunction = () async {
    //   while (loop) {
    //     print("loop");
    //     setState(() {
    //       refreshMover(move);
    //     });
    //   }
    // };
    // await Future.wait([moveFunction(), loopFunction()]);
    // moveFunction();
    refresh();
    locked = false;
    if (game.isDraw() || game.isCheckmate()) {
      setState(() {});
    }
  }

  void clearActiveSquareWidgets() {
    captDestSquareWidgets.clear();
    moveDestSquareWidgets.clear();
    activeSquareWidgets.clear();
  }

  void deactivateSquareWidgets() {
    for (SquareWidgetState squareWidget in captDestSquareWidgets) {
      squareWidget.move = null;
      squareWidget.changeStatus(SquareWidgetStatus.inactive);
    }
    captDestSquareWidgets.clear();
    for (SquareWidgetState squareWidget in moveDestSquareWidgets) {
      squareWidget.move = null;
      squareWidget.changeStatus(SquareWidgetStatus.inactive);
    }
    moveDestSquareWidgets.clear();
    for (SquareWidgetState squareWidget in activeSquareWidgets) {
      squareWidget.changeStatus(SquareWidgetStatus.inactive);
    }
    activeSquareWidgets.clear();
  }

  Text? gameEndMessage() {
    if (game.isDraw()) {
      return const Text("Draw");
    } else if (game.isCheckmate()) {
      gameEnded = true;
      return game.turn == game.whitePlayer
          ? const Text("Black Won")
          : const Text("White Won!");
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    Text? message = gameEndMessage();
    return _GameScope(
        game: game,
        child: Center(
            child: Stack(children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const GameBarWidget(rotate: true),
              BoardWidget(),
              const GameBarWidget()
            ],
          ),
          if (message != null) message
        ])));
  }
}

class _GameScope extends InheritedWidget {
  const _GameScope({required this.game, required super.child});

  final Game game;

  @override
  bool updateShouldNotify(_GameScope oldWidget) {
    return oldWidget.game != game;
  }
}
