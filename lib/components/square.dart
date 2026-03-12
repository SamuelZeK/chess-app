part of 'board.dart';

enum SquareWidgetStatus {
  neutral,
  inactive,
  active,
  moveDest,
  captDest;
}

class SquareWidget extends StatefulWidget {
  final Square square;

  factory SquareWidget.fromSquareNumber(Board board, int squareNumber) {
    Square square =
        board.getSquare(squareNumber % 8, (63 - squareNumber) ~/ 8)!;
    return SquareWidget(square);
  }

  const SquareWidget(this.square, {super.key});

  @override
  State<SquareWidget> createState() => SquareWidgetState();
}

class SquareWidgetState extends State<SquareWidget> {
  late final Square square;
  late final Game game;
  late PieceWidget? pieceWidget;
  late GameTheme gameTheme;
  late SquareWidgetStatus status;
  late GameWidgetState gameWidget;
  Move? move;
  bool waiting = false;

  @override
  void initState() {
    super.initState();
    square = widget.square;
    game = GameWidget.of(context)!.game;
    gameWidget = GameWidget.of(context)!;
    gameTheme = GameWidget.of(context)!.gameTheme;
    pieceWidget = getPieceWidget(square);
    GameWidget.of(context)!.squareWidgets[square] = this;
    status = getStatus();
  }

  void refresh() {
    setState(() {
      pieceWidget = getPieceWidget(square);
      status = getStatus();
    });
  }

  SquareWidgetStatus getStatus() {
    if (pieceWidget == null) return SquareWidgetStatus.neutral;
    if (GameWidget.of(context)!.game.hasTurn(pieceWidget!.piece)) {
      return SquareWidgetStatus.inactive;
    } else {
      return SquareWidgetStatus.neutral;
    }
  }

  void changeStatus(SquareWidgetStatus squareWidgetStatus) {
    setState(() {
      status = squareWidgetStatus;
    });
  }

  void setMove(Move newMove, BuildContext context) {
    setState(() {
      move = newMove;
      if (newMove is Capture || newMove is CapturePromotion) {
        status = SquareWidgetStatus.captDest;
        GameWidget.of(context)!.captDestSquareWidgets.add(this);
      } else {
        status = SquareWidgetStatus.moveDest;
        GameWidget.of(context)!.moveDestSquareWidgets.add(this);
      }
    });
  }

  void makeMove(BuildContext context) {
    // if (waiting) return;
    print("Status is $status");
    if (pieceWidget != null) {
      print("Piece type is ${pieceWidget!.piece.pieceType}");
      print("Piece color is ${pieceWidget!.piece.pieceColor}");
      print(
          "Has turn ${GameWidget.of(context)!.game.hasTurn(pieceWidget!.piece)}");
    }
    if (gameWidget.gameEnded) return;
    if (status == SquareWidgetStatus.neutral) return;
    if (status == SquareWidgetStatus.inactive) {
      if (pieceWidget == null) return;
      GameWidget.of(context)!.deactivateSquareWidgets();
      List<Move> moves = pieceWidget!.piece.possibleMoves();
      for (Move move in moves) {
        SquareWidgetState squareWidgetState =
            GameWidget.of(context)!.squareWidgets[move.newSquare]!;
        // squareWidgetState.changeStatus(SquareWidgetStatus.moveDest);
        squareWidgetState.setMove(move, context);
      }
      changeStatus(SquareWidgetStatus.active);
      GameWidget.of(context)!.activeSquareWidgets.clear();
      GameWidget.of(context)!.activeSquareWidgets.add(this);
    } else if (status == SquareWidgetStatus.active) {
      GameWidget.of(context)!.deactivateSquareWidgets();
    } else if ([SquareWidgetStatus.captDest, SquareWidgetStatus.moveDest]
        .contains(status)) {
      // waiting = true;
      GameWidget.of(context)!.clearActiveSquareWidgets();
      GameWidget.of(context)!.move(move!);
      // waiting = false;
    }
  }

  PieceWidget? getPieceWidget(
    Square square,
  ) {
    Piece? piece = game.squarePieceMap[square];
    return piece == null
        ? null
        : PieceWidget(piece: piece, gameTheme: gameTheme);
  }

  Color getColor() {
    if (status == SquareWidgetStatus.active) {
      return const Color.fromARGB(255, 23, 79, 125);
    } else if (status == SquareWidgetStatus.moveDest) {
      return const Color.fromARGB(255, 30, 120, 75);
    } else if (status == SquareWidgetStatus.captDest) {
      return Colors.redAccent;
    } else {
      return Color(gameTheme.square(square));
    }
  }

  PromotionControllerWidget? getPromotionControllerWidget() {
    if (pieceWidget == null) return null;
    if (pieceWidget!.piece is! Pawn) return null;
    if ((pieceWidget!.piece as Pawn).promotionRequestController == null)
      return null;
    return PromotionControllerWidget(
        promotionRequestController:
            (pieceWidget!.piece as Pawn).promotionRequestController!);
  }

  bool hasToRotate() {
    if (pieceWidget == null) return false;
    if (pieceWidget!.piece.pieceColor == PieceColor.white) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    PromotionControllerWidget? controllerWidget =
        getPromotionControllerWidget();
    return GestureDetector(
        onTap: () {
          print("Gesture Detector");
          setState(() {
            makeMove(context);
          });
        },
        child: AspectRatio(
            aspectRatio: 1 / 1,
            child: Transform.rotate(
                angle: hasToRotate() ? pi : 0,
                child: Stack(children: [
                  Container(
                      key: UniqueKey(), color: getColor(), child: pieceWidget),
                  if (controllerWidget != null)
                    Positioned(
                        bottom: MediaQuery.of(context).size.width / 8,
                        child: controllerWidget)
                ]))));
  }
}

class PromotionRequestWidget extends StatelessWidget {
  final PromotionRequest promotionRequest;

  const PromotionRequestWidget({required this.promotionRequest, super.key});
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: () {
          promotionRequest.resolve();
        },
        child: PieceTypeWidget(
            pieceType: promotionRequest.pieceType,
            pieceColor: promotionRequest.pieceColor,
            gameTheme: GameWidget.of(context)!.gameTheme));
  }
}

class PromotionControllerWidget extends StatelessWidget {
  final PromotionRequestController promotionRequestController;

  const PromotionControllerWidget(
      {required this.promotionRequestController, super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
        children: List.generate(
            promotionRequestController.promotionRequests.length,
            (i) => PromotionRequestWidget(
                promotionRequest:
                    promotionRequestController.promotionRequests[i])));
  }
}
