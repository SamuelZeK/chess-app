import "pieces.dart";
import "chess_board.dart";
import "player.dart";

class History {
  final List<Move> _blackPrevious = [];
  final List<Move> _blackNext = [];
  int blackMoves = 0;
  int blackCurrentMove = 0;
  final List<Move> _whitePrevious = [];
  final List<Move> _whiteNext = [];
  int whiteMoves = 0;
  int whiteCurrentMove = 0;
  PieceColor get turn => blackCurrentMove == whiteCurrentMove
      ? PieceColor.white
      : PieceColor.black;
  List<Move> get previous => _blackPrevious + _whitePrevious;
  List<Move> get next => _blackNext + _whiteNext;

  Piece? lastMover(PieceColor pieceColor) {
    int currentMove =
        pieceColor == PieceColor.white ? whiteCurrentMove : blackCurrentMove;
    List<Move> previousMoves =
        pieceColor == PieceColor.white ? _whitePrevious : _blackPrevious;
    if (currentMove == 0) return null;
    return previousMoves[currentMove - 1].mover;
  }

  void add(Move move) {
    if (move.isBlack) {
      _blackPrevious.add(move);
      _blackNext.clear();
      _whiteNext.clear();
      blackCurrentMove++;
      blackMoves = blackCurrentMove + 1;
    } else {
      _whitePrevious.add(move);
      _blackNext.clear();
      _whiteNext.clear();
      whiteCurrentMove++;
      whiteMoves = whiteCurrentMove + 1;
    }
  }

  List<Move> undo() {
    List<Move> moves = [];
    if (_whitePrevious.isEmpty) return moves;
    if (turn == PieceColor.black) {
      Move lastWhiteMove = _whitePrevious.removeLast();
      _whiteNext.add(lastWhiteMove);
      whiteCurrentMove--;
      moves.add(lastWhiteMove);
    } else {
      Move lastBlackMove = _blackPrevious.removeLast();
      _blackNext.add(lastBlackMove);
      blackCurrentMove--;
      moves.add(lastBlackMove);
    }
    return moves;
  }

  List<Move> doubleUndo() {
    List<Move> moves = [];
    if (_blackPrevious.isEmpty) return moves;
    Move lastWhiteMove = _whitePrevious.removeLast();
    _whiteNext.add(lastWhiteMove);
    whiteCurrentMove--;
    Move lastBlackMove = _blackPrevious.removeLast();
    _blackNext.add(lastBlackMove);
    blackCurrentMove--;
    if (turn == PieceColor.white) {
      moves.add(lastBlackMove);
      moves.add(lastWhiteMove);
    } else {
      moves.add(lastWhiteMove);
      moves.add(lastBlackMove);
    }
    return moves;
  }

  List<Move> redo() {
    List<Move> moves = [];
    if (turn == PieceColor.white) {
      if (_whiteNext.isEmpty) return moves;
      Move lastWhiteMove = _whiteNext.removeLast();
      _whitePrevious.add(lastWhiteMove);
      whiteCurrentMove++;
      moves.add(lastWhiteMove);
    } else {
      if (_blackNext.isEmpty) return moves;
      Move lastBlackMove = _blackNext.removeLast();
      _blackPrevious.add(lastBlackMove);
      blackCurrentMove++;
      moves.add(lastBlackMove);
    }
    return moves;
  }

  List<Move> doubleRedo() {
    List<Move> moves = [];
    if (_whiteNext.isEmpty) return moves;
    Move lastWhiteMove = _whiteNext.removeLast();
    _whiteNext.isEmpty ? null : _whitePrevious.add(lastWhiteMove);
    whiteCurrentMove++;
    Move lastBlackMove = _blackNext.removeLast();
    _blackNext.isEmpty ? null : _blackPrevious.add(lastBlackMove);
    blackCurrentMove++;
    if (turn == PieceColor.white) {
      moves.add(lastWhiteMove);
      moves.add(lastBlackMove);
    } else {
      moves.add(lastBlackMove);
      moves.add(lastWhiteMove);
    }
    return moves;
  }
}

class Game {
  final Board board = Board();
  final History history = History();
  late final Player whitePlayer;
  late final Player blackPlayer;
  late final Map<Square, Piece?> squarePieceMap;
  late Player turn;

  Game() {
    squarePieceMap = initializeMap(board);
    whitePlayer = Player(board, PieceColor.white, squarePieceMap);
    blackPlayer = Player(board, PieceColor.black, squarePieceMap);
    turn = whitePlayer;
  }

  Player oppositeOf(Player player) =>
      player == whitePlayer ? blackPlayer : whitePlayer;

  static Map<Square, Piece?> initializeMap(Board board) {
    Map<Square, Piece?> squarePieceMap = {};
    for (Square square in board.squares) {
      squarePieceMap[square] = null;
    }
    return squarePieceMap;
  }

  Future<Move> _makeMove(Move move) async {
    move.act();
    Move move_ = move;
    if (move is Capture) {
      capturePiece(move.toBeCaptured);
      move_ = move;
    } else if (move is CapturePromotion) {
      capturePiece(move.toBeCaptured);
      PieceType promotedToPieceType =
          await (move.mover as Pawn).attachPromotionRequestController();
      Piece promotedTo = promote(move.mover as Pawn, promotedToPieceType);
      move_ = CompleteCapturePromotion(
          move.mover, move.newSquare, move.toBeCaptured, promotedTo);
    } else if (move is Promotion) {
      PieceType promotedToType =
          await (move.mover as Pawn).attachPromotionRequestController();
      Piece promotedTo = promote(move.mover as Pawn, promotedToType);
      move_ = CompletePromotion(move.mover, move.newSquare, promotedTo);
    } else if (move is CompleteCapturePromotion) {
      promote(move.mover as Pawn, move.promotedTo.pieceType);
      capturePiece(move.toBeCaptured);
      move_ = move;
    } else if (move is CompletePromotion) {
      promote(move.mover as Pawn, move.promotedTo.pieceType);
      move_ = move;
    }
    PieceColor moverColor = move.mover.pieceColor;
    setLastMover(move.mover, moverColor);
    changeTurn();
    return move_;
  }

  Future<Move> _reverseMove(Move move) async {
    Move move_ = move;
    if (move is Capture) {
      move.reverse();
      redeemPiece(move.toBeCaptured);
    } else if (move is CompleteCapturePromotion) {
      redeemPawn(move.mover as Pawn);
      move.reverse();
      redeemPiece(move.toBeCaptured);
    } else if (move is CompletePromotion) {
      redeemPawn(move.mover as Pawn);
      move.reverse();
    } else {
      move.reverse();
    }
    PieceColor moverColor = move.mover.pieceColor;
    setLastMover(history.lastMover(moverColor), moverColor);
    changeTurn();
    return move_;
  }

  void undo() {
    List<Move> moves = history.undo();
    for (Move move in moves) {
      _reverseMove(move);
    }
  }

  void redo() {
    List<Move> moves = history.redo();
    for (Move move in moves) {
      _makeMove(move);
    }
  }

  Future<void> move(Move move) async {
    Move move_ = await _makeMove(move);
    history.add(move_);
    print("History length is ${history.previous.length}");
  }

  Player player(PieceColor pieceColor) =>
      whitePlayer.pieceColor == pieceColor ? whitePlayer : blackPlayer;

  void redeemPiece(Piece piece) {
    player(piece.pieceColor).redeemPiece(piece);
  }

  void redeemPawn(Pawn pawn) => player(pawn.pieceColor).redeemPawn(pawn);

  void capturePiece(Piece piece) {
    player(piece.pieceColor).capturePiece(piece);
  }

  void removePiece(Piece piece) {
    player(piece.pieceColor).removePiece(piece);
  }

  Piece promote(Pawn pawn, PieceType pieceType) =>
      player(pawn.pieceColor).promote(pawn, pieceType);

  List<Move> moves(Player player) => player.getMoves();

  void setLastMover(Piece? piece, PieceColor pieceColor) {
    player(pieceColor).setLastMover(piece);
  }

  void changeTurn() {
    turn = turn == whitePlayer ? blackPlayer : whitePlayer;
  }

  bool isDraw() => turn.isDraw();

  bool isCheckmate() => turn.isCheckmate();

  bool hasTurn(Piece piece) => turn.pieces.contains(piece);

  // Map<Square, Piece?> squarePieceMap = {};
}
