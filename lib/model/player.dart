import "pieces.dart";
import "chess_board.dart";

class Player {
  final Board board;
  final PieceColor pieceColor;
  late final Map<Square, Piece?> squarePieceMap;
  late List<Pawn> pawns;
  late List<Bishop> bishops;
  late List<Knight> knights;
  late List<Rook> rooks;
  late List<Queen> queens;
  late final King king;
  final List<Piece> _capturedPieces = [];
  final List<Pawn> _promotedPawns = [];
  Piece? lastMover;

  late List<Pawn> livePawns = [...pawns];
  late List<Bishop> liveBishops = [...bishops];
  late List<Knight> liveKnights = [...knights];
  late List<Rook> liveRooks = [...rooks];
  late List<Queen> liveQueens = [...queens];

  List<Piece> get pieces {
    List<Piece> pieces_ = [];
    for (Piece pawn in pawns) {
      pieces_.add(pawn);
    }
    for (Piece bishop in bishops) {
      pieces_.add(bishop);
    }
    for (Piece knight in knights) {
      pieces_.add(knight);
    }
    for (Piece rook in rooks) {
      pieces_.add(rook);
    }
    for (Piece queen in queens) {
      pieces_.add(queen);
    }
    pieces_.add(king as Piece);
    return pieces_;
  } /* {
    List<Piece> pieces_ = [];
    pieces_.addAll(pawns);
    pieces_.addAll(bishops);
    pieces_.addAll(knights);
    pieces_.addAll(rooks);
    pieces_.addAll(queens);
    pieces_.add(king);
    return pieces_;
  } */

  get livePieces {
    List<Piece> livePieces_ = [];
    livePieces_.addAll(livePawns);
    livePieces_.addAll(liveBishops);
    livePieces_.addAll(liveKnights);
    livePieces_.addAll(liveRooks);
    livePieces_.addAll(liveQueens);
    livePieces_.add(king);
    return livePieces_;
  }

  Player(this.board, this.pieceColor, this.squarePieceMap) {
    king = King.create(
        square: board.getSquare(PieceColor.kingColumn, pieceColor.kingRow)!,
        pieceColor: pieceColor,
        board: board,
        squarePieceMap: squarePieceMap);
    pawns = List.generate(
        8,
        (i) => Pawn.create(
            king: king,
            square: board.getSquare(i, pieceColor.pawnRow)!,
            pieceColor: pieceColor,
            board: board,
            squarePieceMap: squarePieceMap));
    bishops = PieceColor.bishopColumns
        .map((i) => Bishop.create(
            king: king,
            square: board.getSquare(i, pieceColor.bishopRow)!,
            pieceColor: pieceColor,
            board: board,
            squarePieceMap: squarePieceMap))
        .toList();
    knights = PieceColor.knightColumns
        .map((i) => Knight.create(
            king: king,
            square: board.getSquare(i, pieceColor.knightRow)!,
            pieceColor: pieceColor,
            board: board,
            squarePieceMap: squarePieceMap))
        .toList();
    rooks = PieceColor.rookColumns
        .map((i) => Rook.create(
            king: king,
            square: board.getSquare(i, pieceColor.rookRow)!,
            pieceColor: pieceColor,
            board: board,
            squarePieceMap: squarePieceMap))
        .toList();
    queens = [
      Queen.create(
          king: king,
          square: board.getSquare(PieceColor.queenColumn, pieceColor.queenRow)!,
          pieceColor: pieceColor,
          board: board,
          squarePieceMap: squarePieceMap)
    ];
    king.setRooks(rooks);
  }

  Piece promote(Pawn pawn, PieceType pieceType) {
    Piece piece;
    pawns.remove(pawn);
    _promotedPawns.add(pawn);
    if (pieceType == PieceType.queen) {
      piece = Queen.create(
          king: pawn.king,
          square: pawn.square,
          pieceColor: pawn.pieceColor,
          board: pawn.board,
          squarePieceMap: pawn.squarePieceMap);
      queens.add(piece as Queen);
    } else if (pieceType == PieceType.rook) {
      piece = Rook.create(
          king: pawn.king,
          square: pawn.square,
          pieceColor: pawn.pieceColor,
          board: pawn.board,
          squarePieceMap: pawn.squarePieceMap);
      rooks.add(piece as Rook);
    } else if (pieceType == PieceType.knight) {
      piece = Knight.create(
          king: pawn.king,
          square: pawn.square,
          pieceColor: pawn.pieceColor,
          board: pawn.board,
          squarePieceMap: pawn.squarePieceMap);
      knights.add(piece as Knight);
    } else {
      piece = Bishop.create(
          king: pawn.king,
          square: pawn.square,
          pieceColor: pawn.pieceColor,
          board: pawn.board,
          squarePieceMap: pawn.squarePieceMap);
      bishops.add(piece as Bishop);
    }
    return piece;
  }

  void demote(Pinnable piece) {
    Pawn pawn = Pawn.create(
        king: piece.king,
        square: piece.square,
        pieceColor: piece.pieceColor,
        board: piece.board,
        squarePieceMap: piece.squarePieceMap);
    removePiece(piece);
    addPiece(pawn);
  }

  void addPiece(Piece piece) {
    if (piece is Pawn) {
      livePawns.add(piece);
    } else if (piece is Bishop) {
      liveBishops.add(piece);
    } else if (piece is Knight) {
      liveKnights.add(piece);
    } else if (piece is Rook) {
      liveRooks.add(piece);
    } else if (piece is Queen) {
      liveQueens.add(piece);
    }
    squarePieceMap[piece.square] = piece;
  }

  void redeemPiece(Piece piece) {
    _capturedPieces.remove(piece);
    addPiece(piece);
  }

  void redeemPawn(Pawn pawn) {
    _promotedPawns.remove(pawn);
    addPiece(pawn);
  }

  void capturePiece(Piece piece) {
    removePiece(piece);
    _capturedPieces.add(piece);
  }

  void removePiece(Piece piece) {
    if (piece is Pawn) {
      livePawns.remove(piece);
    } else if (piece is Bishop) {
      liveBishops.remove(piece);
    } else if (piece is Knight) {
      liveKnights.remove(piece);
    } else if (piece is Rook) {
      liveRooks.remove(piece);
      king.removeRook(piece);
    } else if (piece is Queen) {
      liveQueens.remove(piece);
    }
  }

  void setSquarePieceMap(Map<Square, Piece?> squarePieceMap) {
    this.squarePieceMap = squarePieceMap;
    for (Piece piece in pieces) {
      piece.setSquarePieceMap(squarePieceMap);
    }
  }

  List<Move> getMoves() {
    List<Move> moves = [];
    for (Piece piece in livePieces) {
      moves += piece.possibleMoves();
    }
    return moves;
  }

  bool hasMoves() => getMoves().isNotEmpty;

  bool isCheck() => king.threats().isNotEmpty;

  bool isCheckmate() {
    if (!isCheck()) return false;
    for (Move move in getMoves()) {
      int count = 0;
      for (Threat threat in king.threats()) {
        if (threat.canBeAvoidedBy(move)) count++;
      }
      if (count == king.threats().length) return false;
    }
    return true;
  }

  void setLastMover(Piece? piece) {
    lastMover?.isLastMover = false;
    lastMover = piece;
    if (piece != null) piece.isLastMover = true;
  }

  bool isDraw() => !(isCheckmate() || hasMoves());
}
