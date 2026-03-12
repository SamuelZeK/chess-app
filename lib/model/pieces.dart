import "dart:math";
import "dart:async";
import "chess_board.dart";

enum PieceType {
  pawn('pawn'),
  bishop("bishop"),
  knight("knight"),
  rook("rook"),
  queen("queen"),
  king("king");

  final String name;
  const PieceType(this.name);
}

enum AttackType {
  pawn([
    [0, 1]
  ], PathType.straight),
  straight([
    [-1, 0],
    [1, 0],
    [0, 1],
    [0, -1]
  ], PathType.straight),
  diagonal([
    [1, 1],
    [-1, -1],
    [1, -1],
    [-1, 1]
  ], PathType.diagonal),
  hop([
    [1, 2],
    [2, 1],
    [2, -1],
    [1, -2],
    [-1, -2],
    [-2, -1],
    [-2, 1],
    [-1, 2]
  ], PathType.hop);

  const AttackType(this.moveDirections, this.pathType);

  final List<List<int>> moveDirections;
  final PathType pathType;
}

enum AttackReach {
  recursive(8),
  single(1);

  const AttackReach(this._attackReach);

  final int _attackReach;

  get attackReach => _attackReach;
}

enum ThreatType {
  blockable,
  unblockable;
}

class Piece {
  late PieceType pieceType;
  final PieceColor pieceColor;
  Square square;
  final Board board;
  late final Map<Square, Piece?> squarePieceMap;
  final List<AttackType> attackTypes;
  final List<AttackType> attackDirections;
  final List<AttackType> moveDirections;
  late final AttackReach attackReach;
  late final MoveGetter allMoves;
  late final List<GetPiece> getPieceHorizontal;
  late final List<GetPiece> getPieceVertical;
  late final List<GetPiece> getPieceDexter;
  late final List<GetPiece> getPieceSinister;
  late final List<GetPiece> getPieceL;
  Move? lastMove;
  bool isLastMover = false;
  Piece._(
      {required this.pieceType,
      required this.attackTypes,
      required this.attackDirections,
      required this.moveDirections,
      required this.attackReach,
      required this.pieceColor,
      required this.square,
      required this.board,
      required this.squarePieceMap}) {
    allMoves = MoveGetter(this, board);
    getPieceHorizontal = [GetPiece(1, 0, this), GetPiece(-1, 0, this)];
    getPieceVertical = [GetPiece(0, -1, this), GetPiece(0, 1, this)];
    getPieceDexter = [GetPiece(-1, 1, this), GetPiece(1, -1, this)];
    getPieceSinister = [GetPiece(1, 1, this), GetPiece(-1, -1, this)];
    getPieceL = AttackType.hop.moveDirections
        .map((pair) => GetPiece(pair[0], pair[1], this, isRecursive: false))
        .toList();
  }

  bool isPawn() => pieceType == PieceType.pawn;
  bool isBishop() => pieceType == PieceType.bishop;
  bool isKnight() => pieceType == PieceType.knight;
  bool isRook() => pieceType == PieceType.rook;
  bool isQueen() => pieceType == PieceType.queen;
  bool isKing() => pieceType == PieceType.king;

  static bool areOpponents(Piece piece1, Piece piece2) =>
      piece1.pieceColor != piece2.pieceColor;

  void setSquarePieceMap(Map<Square, Piece?> squarePieceMap) {
    this.squarePieceMap = squarePieceMap;
  }

  int get lastRow => pieceColor == PieceColor.black ? 0 : 7;

  List<GetPiece> get getPieces =>
      getPieceHorizontal + getPieceVertical + getPieceDexter + getPieceSinister;

  List<List<GetPiece>> get getPieceLists => [
        getPieceHorizontal,
        getPieceVertical,
        getPieceDexter,
        getPieceSinister,
        getPieceL
      ];

  List<List<GetPiece>> get getNonHopPieceLists =>
      [getPieceHorizontal, getPieceVertical, getPieceDexter, getPieceSinister];

  List<Move> possibleMoves() {
    List<Move> moves_ = allMoves();
    List<Move> possibleMoves_ = [];
    if (this is King) {
      List<Threat> threats = (this as King).threats();
      for (Move move in moves_) {
        if (threats.isNotEmpty &&
            !threats.every((Threat threat) => threat.canBeAvoidedBy(move))) {
          print("Some threats can not be avoided by this move.");
          continue;
        }
        if (!(this as King).isMoveDangerous(move)) {
          print("Move is not dangerous");
          possibleMoves_.add(move);
        }
      }
      return possibleMoves_;
    }

    for (Move move in moves_) {
      List<Threat> threats = (this as Pinnable).king.threats();
      if (threats.isNotEmpty &&
          !threats.every((Threat threat) => threat.canBeAvoidedBy(move))) {
        print("Can not avoid threat");
        continue;
      }

      if ((this as Pinnable).pins().every(move.okayWith)) {
        possibleMoves_.add(move);
      }
    }
    // print((this as Pinnable).pins());
    return possibleMoves_;
  }

  bool isPathClear(Square square1, Square square2) {
    if (![PathType.straight, PathType.diagonal]
        .contains(board.pathType(square1, square2))) return false;
    int rowDir = (square2.row - square1.row).sign;
    int columnDir = (square2.column - square1.column).sign;
    Square tempSquare = board.fromPosition(square1, columnDir, rowDir)!;
    while (tempSquare != square2) {
      if (squarePieceMap[tempSquare] != null) return false;
      tempSquare = board.fromPosition(tempSquare, columnDir, rowDir)!;
    }
    return true;
  }

  bool attackReaches(Square square2) {
    PathType pathType = board.pathType(square, square2);
    if (attackTypes.every((attackType) => attackType.pathType != pathType)) {
      return false;
    }
    if (pathType == PathType.hop) return true;
    if (!isPathClear(square, square2)) return false;
    if (attackReach == AttackReach.single &&
        board.diagonalDistance(square, square2) > 1) {
      return false;
    }
    return true;
  }
}

class Pin {
  final Pinnable pinned;
  final Piece pin;
  final Board board;
  late final List<Square> path;

  King get threatened => pinned.king;

  Pin(this.pinned, this.pin, this.board) {
    path = setPath(threatened, pin, board);
  }

  static List<Square> setPath(King threatened, Piece pin, Board board) {
    List<Square> path_ = [];
    int horDis = threatened.square.column - pin.square.column;
    int verDis = threatened.square.row - pin.square.row;
    int row = pin.square.row;
    int col = pin.square.column;
    for (int _
        in List.generate(max(horDis.abs(), verDis.abs()) - 1, (i) => i + 1)) {
      col += horDis.sign;
      row += verDis.sign;
      path_.add(board.getSquare(row, col)!);
    }
    return path_;
  }

  bool canBeAvoidedBy(Move move) {
    if (move is Capture) {
      return move.toBeCaptured == pin;
    } else if (move is CapturePromotion) {
      return move.toBeCaptured == pin;
    }
    return false;
  }
}

mixin Pinnable on Piece {
  King get king;
  List<Pin> pins() {
    List<Pin> pins = [];
    for (List<GetPiece> getPieceList in [
      getPieceHorizontal,
      getPieceVertical,
      getPieceDexter,
      getPieceSinister
    ]) {
      List<Piece?> pieces = [getPieceList[0](), getPieceList[1]()];
      if (pieces.contains(null)) continue;
      for (int i in [0, 1]) {
        if (pieces[i]!.pieceType == PieceType.king &&
            !Piece.areOpponents(this, pieces[i]!) &&
            Piece.areOpponents(this, pieces[1 - i]!) &&
            pieces[1 - i]!.attackReaches(pieces[i]!.square)) {
          Pin pin = Pin(this, pieces[1 - i]!, board);
          pins.add(pin);
        }
      }
    }
    // for (List<GetPiece> getPieceList in [getPieceDexter, getPieceSinister]) {
    //   List<Piece?> pieces = [getPieceList[0](), getPieceList[1]()];
    //   if (pieces.contains(null)) continue;
    //   for (int i in [0, 1]) {
    //     if (pieces[i]!.pieceType == PieceType.king &&
    //         !Piece.areOpponents(this, pieces[i]!) &&
    //         Piece.areOpponents(this, pieces[1 - i]!) &&
    //         pieces[1 - i]!.attackTypes.contains(AttackType.diagonal)) {
    //       if (pieces[1 - i] is! Pawn) {
    //         Pin pin = Pin(this, pieces[1 - i]!, board);
    //         pins.add(pin);
    //       }
    //     }
    //   }
    // }
    return pins;
  }
}

class Pawn extends Piece with Pinnable {
  @override
  late final King king;
  bool hasMoved = false;
  bool isLastMoveDouble = false;
  PromotionRequestController? promotionRequestController;
  Pawn._(
      {required super.pieceColor,
      required super.square,
      required super.board,
      required super.squarePieceMap})
      : super._(
            pieceType: PieceType.pawn,
            attackTypes: [AttackType.diagonal],
            attackDirections: [AttackType.diagonal],
            moveDirections: [AttackType.straight],
            attackReach: AttackReach.single);

  factory Pawn.create(
      {required PieceColor pieceColor,
      required Square square,
      required King king,
      required Board board,
      required Map<Square, Piece?> squarePieceMap}) {
    Pawn pawn = Pawn._(
        pieceColor: pieceColor,
        square: square,
        board: board,
        squarePieceMap: squarePieceMap);
    pawn.king = king;
    pawn.squarePieceMap[square] = pawn;
    return pawn;
  }

  Future<PieceType> attachPromotionRequestController() async {
    PieceType pieceType_ = PieceType.pawn;
    var (promotionRequestController, stream) =
        PromotionRequestController.create(this);
    this.promotionRequestController = promotionRequestController;
    await for (PieceType pieceType in stream) {
      pieceType_ = pieceType;
      this.promotionRequestController = null;
    }
    return pieceType_;
  }

  // set pieceType(PieceType pieceType) => _pieceType = pieceType;
}

class Bishop extends Piece with Pinnable {
  @override
  late final King king;
  Bishop._(
      {required super.pieceColor,
      required super.square,
      required super.board,
      required super.squarePieceMap})
      : super._(
            pieceType: PieceType.bishop,
            attackTypes: [AttackType.diagonal],
            attackDirections: [AttackType.diagonal],
            moveDirections: [AttackType.diagonal],
            attackReach: AttackReach.recursive);

  factory Bishop.create(
      {required PieceColor pieceColor,
      required Square square,
      required King king,
      required Board board,
      required Map<Square, Piece?> squarePieceMap}) {
    Bishop bishop = Bishop._(
        pieceColor: pieceColor,
        square: square,
        board: board,
        squarePieceMap: squarePieceMap);
    bishop.king = king;
    bishop.squarePieceMap[square] = bishop;
    return bishop;
  }
}

class Knight extends Piece with Pinnable {
  @override
  late final King king;
  Knight._(
      {required super.pieceColor,
      required super.square,
      required super.board,
      required super.squarePieceMap})
      : super._(
            pieceType: PieceType.knight,
            attackTypes: [AttackType.hop],
            attackDirections: [AttackType.hop],
            moveDirections: [AttackType.hop],
            attackReach: AttackReach.single);

  factory Knight.create(
      {required PieceColor pieceColor,
      required Square square,
      required King king,
      required Board board,
      required Map<Square, Piece?> squarePieceMap}) {
    Knight knight = Knight._(
        pieceColor: pieceColor,
        square: square,
        board: board,
        squarePieceMap: squarePieceMap);
    knight.king = king;
    knight.squarePieceMap[square] = knight;
    return knight;
  }
}

class Rook extends Piece with Pinnable {
  @override
  late final King king;
  bool hasMoved = false;

  Rook._(
      {required super.pieceColor,
      required super.square,
      required super.board,
      required super.squarePieceMap})
      : super._(
            pieceType: PieceType.rook,
            attackTypes: [AttackType.straight],
            attackDirections: [AttackType.straight],
            moveDirections: [AttackType.straight],
            attackReach: AttackReach.recursive);

  factory Rook.create(
      {required PieceColor pieceColor,
      required Square square,
      required King king,
      required Board board,
      required Map<Square, Piece?> squarePieceMap}) {
    Rook rook = Rook._(
        pieceColor: pieceColor,
        square: square,
        board: board,
        squarePieceMap: squarePieceMap);
    rook.king = king;
    rook.squarePieceMap[square] = rook;
    return rook;
  }
}

class Queen extends Piece with Pinnable {
  @override
  late final King king;
  Queen._(
      {required super.pieceColor,
      required super.square,
      required super.board,
      required super.squarePieceMap})
      : super._(
            pieceType: PieceType.queen,
            attackTypes: [AttackType.straight, AttackType.diagonal],
            attackDirections: [AttackType.straight, AttackType.diagonal],
            moveDirections: [AttackType.straight, AttackType.diagonal],
            attackReach: AttackReach.recursive);

  factory Queen.create(
      {required PieceColor pieceColor,
      required Square square,
      required King king,
      required Board board,
      required Map<Square, Piece?> squarePieceMap}) {
    Queen queen = Queen._(
        pieceColor: pieceColor,
        square: square,
        board: board,
        squarePieceMap: squarePieceMap);
    queen.king = king;
    queen.squarePieceMap[square] = queen;
    return queen;
  }
}

class King extends Piece {
  bool hasMoved = false;

  Rook? leftRook;
  Rook? rightRook;

  List<Rook> get rooks {
    List<Rook> rooks_ = [];
    if (leftRook != null) rooks_.add(leftRook!);
    if (rightRook != null) rooks_.add(rightRook!);
    return rooks_;
  }

  King._(
      {required super.pieceColor,
      required super.square,
      required super.board,
      required super.squarePieceMap})
      : super._(
            pieceType: PieceType.king,
            attackTypes: [AttackType.straight, AttackType.diagonal],
            attackDirections: [AttackType.straight, AttackType.diagonal],
            moveDirections: [AttackType.straight, AttackType.diagonal],
            attackReach: AttackReach.single);

  factory King.create(
      {required PieceColor pieceColor,
      required Square square,
      required Board board,
      required Map<Square, Piece?> squarePieceMap}) {
    King king = King._(
        pieceColor: pieceColor,
        square: square,
        board: board,
        squarePieceMap: squarePieceMap);
    king.squarePieceMap[square] = king;
    return king;
  }

  void setRooks(List<Rook> rooks) {
    int left = 0;
    (rooks[0].square.column - square.column).sign == pieceColor.left
        ? left = 0
        : left = 1;
    leftRook = rooks[left];
    rightRook = rooks[1 - left];
  }

  void removeRook(Rook rook) {
    if (rook == leftRook) leftRook = null;
    if (rook == rightRook) rightRook = null;
  }

  List<Move> castleMoves() {
    List<Move> moves = [];
    if (threats().isNotEmpty) return moves;
    List<Piece> kingNeighbours = [];
    if (hasMoved) return moves;
    for (GetPiece getPiece in getPieceHorizontal) {
      if (getPiece() != null) kingNeighbours.add(getPiece()!);
    }
    for (Rook rook in rooks) {
      if (!rook.hasMoved && kingNeighbours.contains(rook)) {
        Square square_ = square;
        int direction = (rook.square.column - square.column).sign;
        Square newSquare = board.fromPosition(square, direction * 2, 0)!;
        Square rookSquare = board.fromPosition(square, direction, 0)!;
        bool isSafe = true;
        while (square_ != rook.square) {
          square_ = board.fromPosition(square_, direction, 0)!;
          if (isMoveDangerous(Move(this, square_))) {
            isSafe = false;
            break;
          }
        }
        if (!isSafe) continue;
        Move move = Castle(this, newSquare, rook, rookSquare);
        moves.add(move);
      }
    }
    return moves;
  }

  bool isMoveDangerous(Move move) {
    Square newSquare = move.newSquare;
    // int i = 0;
    for (GetPiece getPiece in getPieceHorizontal +
        getPieceVertical +
        getPieceDexter +
        getPieceSinister +
        getPieceL) {
      // i++;
      GetPiece getPieceWithSquare = getPiece.withSquare(newSquare);
      // if (getPieceWithSquare() != null) {
      //   print(
      //       "No $i ${getPieceWithSquare()!.pieceType} at square (column ${getPieceWithSquare()!.square.column} row ${getPieceWithSquare()!.square.row})");
      // }
      if (getPieceWithSquare() != null &&
          Piece.areOpponents(getPieceWithSquare()!, this) &&
          getPieceWithSquare()!.attackReaches(newSquare)) {
        // print("${getPieceWithSquare()!.pieceType} can attack at square (column ${newSquare.column} row ${newSquare.row})");
        return true;
      }
    }
    return false;
  }

  List<Threat> threats() {
    List<Threat> threats = [];
    for (GetPiece getPiece in getPieceHorizontal + getPieceVertical) {
      if (getPiece() != null &&
          Piece.areOpponents(getPiece()!, this) &&
          getPiece()!.attackTypes.contains(AttackType.straight) &&
          (getPiece()! is! King)) {
        threats.add(Threat(this, getPiece()!, ThreatType.blockable, board));
      }
    }
    for (GetPiece getPiece in getPieceDexter + getPieceSinister) {
      if (getPiece() != null &&
          Piece.areOpponents(getPiece()!, this) &&
          getPiece()!.attackTypes.contains(AttackType.diagonal) &&
          (getPiece()! is! King)) {
        if (getPiece()! is Pawn) {
          if (board.diagonalDistance(getPiece()!.square, square) == 1) {
            threats.add(Threat(this, getPiece()!, ThreatType.blockable, board));
          }
        } else {
          threats.add(Threat(this, getPiece()!, ThreatType.blockable, board));
        }
      }
    }
    for (GetPiece getPiece in getPieceL) {
      if (getPiece() != null &&
          Piece.areOpponents(getPiece()!, this) &&
          getPiece()!.attackTypes.contains(AttackType.hop)) {
        threats.add(Threat(this, getPiece()!, ThreatType.unblockable, board));
      }
    }
    return threats;
  }
}

class Threat {
  final King threatened;
  final Piece threat;
  final ThreatType threatType;
  final Board board;
  late final List<Square> coverablePath;
  late final List<Square> totalPath;

  Threat(this.threatened, this.threat, this.threatType, this.board) {
    coverablePath = setPath(threatened, threat, threatType, board);
    totalPath = setTotalPath(threatened, threat, threatType, board);
  }

  static List<Square> setPath(
      King threatened, Piece threat, ThreatType threatType, Board board) {
    List<Square> path_ = [];
    if (threatType == ThreatType.unblockable) {
      return path_;
    } else {
      int horDis = threat.square.column - threatened.square.column;
      int verDis = threat.square.row - threatened.square.row;
      int row = threatened.square.row;
      int col = threatened.square.column;
      for (int _
          in List.generate(max(horDis.abs(), verDis.abs()) - 1, (i) => i + 1)) {
        col += horDis.sign;
        row += verDis.sign;
        path_.add(board.getSquare(col, row)!);
      }
      return path_;
    }
  }

  static List<Square> setTotalPath(
      King threatened, Piece threat, ThreatType threatType, Board board) {
    List<Square> path_ = [];
    if (threatType == ThreatType.unblockable) {
      return path_;
    } else {
      int horDis = threatened.square.column - threat.square.column;
      int verDis = threatened.square.row - threat.square.row;
      int row = threat.square.row + verDis.sign;
      int col = threat.square.column + horDis.sign;
      Square? square = board.getSquare(col, row);
      while (square != null &&
          (threat.squarePieceMap[square] == null ||
              threat.squarePieceMap[square] == threatened)) {
        path_.add(square);
        row += verDis.sign;
        col += horDis.sign;
        square = board.getSquare(col, row);
      }
      // for (int _
      //     in List.generate(max(horDis.abs(), verDis.abs()) - 1, (i) => i + 1)) {
      //   col += horDis.sign;
      //   row += verDis.sign;
      //   path_.add(board.getSquare(col, row)!);
      // }
      return path_;
    }
  }

  bool canBeAvoidedBy(Move move) {
    if (move.mover is King) {
      return _canBeAvoidedByKing(move);
    }
    if (move is Capture) {
      return move.toBeCaptured == threat;
    } else if (move is CapturePromotion) {
      return move.toBeCaptured == threat;
    }
    return coverablePath.contains(move.newSquare);
    // if (move.mover is King) {
    //   return coverablePath.contains(move.newSquare);
    // }
  }

  bool _canBeAvoidedByKing(Move move) {
    if (move is Capture) {
      return move.toBeCaptured == threat || !totalPath.contains(move.newSquare);
    }
    return !totalPath.contains(move.newSquare);
  }
}

class MoveGetterIn1D {
  Piece piece;
  Board board;
  int horizontal;
  int vertical;
  AttackReach attackReach;

  MoveGetterIn1D(
      this.piece, this.board, this.horizontal, this.vertical, this.attackReach);

  List<Move> call() {
    List<Move> moves = [];
    Square? tempSquare = board.fromPosition(piece.square, horizontal, vertical);
    if (piece.isPawn()) {
      if (horizontal != 0) {
        if (tempSquare != null) {
          Piece? curPiece = piece.squarePieceMap[tempSquare];
          if (curPiece != null &&
              Piece.areOpponents(curPiece, piece) &&
              !curPiece.isKing()) {
            if (curPiece.square.row == piece.lastRow) {
              Move move = CapturePromotion(piece, tempSquare, curPiece);
              moves.add(move);
            } else {
              Move move = Capture(piece, tempSquare, curPiece);
              moves.add(move);
            }
          }
          Square square =
              board.fromPosition(tempSquare, 0, piece.pieceColor.backward)!;
          curPiece = piece.squarePieceMap[square];
          if (curPiece != null &&
              Piece.areOpponents(curPiece, piece) &&
              curPiece.isPawn() &&
              (curPiece as Pawn).isLastMoveDouble &&
              curPiece.isLastMover) {
            Move move = Capture(piece, tempSquare, curPiece);
            moves.add(move);
          }
        }
        return moves;
      }
    }
    int remainingReach = attackReach.attackReach;
    while (tempSquare != null && remainingReach > 0) {
      Piece? curPiece = piece.squarePieceMap[tempSquare];
      if (curPiece == null) {
        if ((piece is Pawn) && (tempSquare.row == piece.lastRow)) {
          Move move = Promotion(piece, tempSquare);
          moves.add(move);
        } else {
          Move move = Move(piece, tempSquare);
          moves.add(move);
        }
        tempSquare = board.fromPosition(tempSquare, horizontal, vertical);
        remainingReach--;
        if (piece.isPawn()) {
          if ((piece as Pawn).hasMoved) break;
          Piece? curPiece = piece.squarePieceMap[tempSquare];
          if (curPiece == null) {
            Move move = Move(piece, tempSquare!);
            moves.add(move);
            move.initTwoPawn = true;
          }
          break;
        }
      } else if (piece.isPawn()) {
        break;
      } else if (Piece.areOpponents(curPiece, piece) && !curPiece.isKing()) {
        Move move = Capture(piece, tempSquare, curPiece);
        moves.add(move);
        break;
      } else {
        break;
      }
    }
    return moves;
  }
}

class MoveGetter {
  Piece piece;
  Board board;
  late final List<MoveGetterIn1D> moveGetters;

  MoveGetter(this.piece, this.board) {
    moveGetters = setMoveGetters();
  }

  List<MoveGetterIn1D> setMoveGetters() {
    if (piece.pieceType == PieceType.pawn) {
      List<MoveGetterIn1D> moveGetters = [];
      MoveGetterIn1D moveGetterIn1D = MoveGetterIn1D(
          piece, board, 0, piece.pieceColor.forward, AttackReach.single);
      moveGetters.add(moveGetterIn1D);
      for (int horizontalDirection in [
        piece.pieceColor.right,
        piece.pieceColor.left
      ]) {
        MoveGetterIn1D moveGetterIn1D = MoveGetterIn1D(piece, board,
            horizontalDirection, piece.pieceColor.forward, AttackReach.single);
        moveGetters.add(moveGetterIn1D);
      }
      return moveGetters;
    }
    List<MoveGetterIn1D> moveGetters = [];
    for (AttackType attackType in piece.attackTypes) {
      for (List<int> moveDirection in attackType.moveDirections) {
        MoveGetterIn1D moveGetterIn1D = MoveGetterIn1D(piece, board,
            moveDirection[0], moveDirection[1], piece.attackReach);
        moveGetters.add(moveGetterIn1D);
      }
    }
    return moveGetters;
  }

  List<Move> call() {
    List<Move> moves = [];
    for (MoveGetterIn1D moveGetterIn1D in moveGetters) {
      moves.addAll(moveGetterIn1D());
    }
    if (piece.isKing()) moves += (piece as King).castleMoves();
    return moves;
  }
}

class GetPiece {
  int horizontal;
  int vertical;
  Piece? piece;
  Square? square;
  late Board board;
  late Map<Square, Piece?> squarePieceMap;
  bool isRecursive;

  GetPiece(this.horizontal, this.vertical, this.piece,
      {this.isRecursive = true}) {
    board = piece!.board;
    squarePieceMap = piece!.squarePieceMap;
  }

  GetPiece.fromSquare(this.horizontal, this.vertical, this.square, this.board,
      this.squarePieceMap,
      {this.isRecursive = true});

  GetPiece withSquare(Square square) =>
      GetPiece.fromSquare(horizontal, vertical, square, board, squarePieceMap);

  Piece? call() {
    Square square_ = square ?? piece!.square;
    Square? tempSquare = board.fromPosition(square_, horizontal, vertical);
    Piece? curPiece;
    while (tempSquare != null) {
      curPiece = squarePieceMap[tempSquare];
      if (curPiece != null) {
        return curPiece;
      }
      if (!isRecursive) break;
      tempSquare = board.fromPosition(tempSquare, horizontal, vertical);
    }
    return null;
  }
}

class Move {
  final Piece mover;
  final Square oldSquare;
  final Square newSquare;
  bool initTwoPawn = false;
  bool firstRookMove = false;
  bool firstKingMove = false;
  Move(this.mover, this.newSquare) : oldSquare = mover.square;

  void act() {
    mover.squarePieceMap[oldSquare] = null;
    mover.square = newSquare;
    mover.squarePieceMap[newSquare] = mover;
    if (mover is Pawn) {
      (mover as Pawn).hasMoved = true;
      (mover as Pawn).isLastMoveDouble = initTwoPawn;
    } else if (mover is Rook) {
      if (!(mover as Rook).hasMoved) {
        firstRookMove = true;
        (mover as Rook).hasMoved = true;
      }
    } else if (mover is King) {
      if (!(mover as King).hasMoved) {
        firstKingMove = true;
        (mover as King).hasMoved = true;
      }
    }
    // return MoveEvent(mover, newSquare);
  }

  void reverse() {
    mover.squarePieceMap[newSquare] = null;
    mover.square = oldSquare;
    mover.squarePieceMap[oldSquare] = mover;
    if (mover is Pawn) {
      if (oldSquare.row == mover.pieceColor.pawnRow) {
        (mover as Pawn).hasMoved = false;
        (mover as Pawn).isLastMoveDouble = false;
      }
    } else if (mover is Rook) {
      if (firstRookMove) {
        (mover as Rook).hasMoved = false;
      }
    } else if (mover is King) {
      if (firstKingMove) {
        (mover as King).hasMoved = false;
      }
    }
    // return MoveEvent(mover, newSquare);
  }

  bool okayWith(Pin pin) {
    if (pin.canBeAvoidedBy(this)) return true;
    return pin.path.contains(newSquare);
  }

  bool get isBlack => mover.pieceColor == PieceColor.black;
  bool get isWhite => mover.pieceColor == PieceColor.white;
}

class Castle extends Move {
  final Rook rook;
  final Square rookOldSquare;
  final Square rookNewSquare;

  Castle(super.mover, super.newSquare, this.rook, this.rookNewSquare)
      : rookOldSquare = rook.square;

  @override
  void act() {
    mover.squarePieceMap[oldSquare] = null;
    mover.square = newSquare;
    mover.squarePieceMap[newSquare] = mover;
    rook.squarePieceMap[rookOldSquare] = null;
    rook.square = rookNewSquare;
    rook.squarePieceMap[rookNewSquare] = rook;
    // return CastleEvent(mover, newSquare, rook, rookNewSquare);
  }

  @override
  void reverse() {
    super.reverse();
    rook.squarePieceMap[rookNewSquare] = null;
    rook.square = rookOldSquare;
    rook.squarePieceMap[rookOldSquare] = rook;
  }
}

class Capture extends Move {
  final Piece toBeCaptured;
  Capture(Piece mover, Square newSquare, this.toBeCaptured)
      : super(mover, newSquare);

  @override
  void act() {
    mover.squarePieceMap[toBeCaptured.square] = null;
    super.act();
    // return CaptureEvent(mover, newSquare, toBeCaptured);
  }
}

class Promotion extends Move {
  Promotion(Piece mover, Square newSquare) : super(mover, newSquare);

  @override
  void act() {
    super.act();
    // return PromotionEvent(mover, newSquare);
  }
}

class CompletePromotion extends Move {
  final Piece promotedTo;
  CompletePromotion(super.mover, super.newSquare, this.promotedTo);

  @override
  void act() {
    super.act();
    // return CompletePromotionEvent(mover, newSquare, promotedTo);
  }
}

class CapturePromotion extends Move {
  final Piece toBeCaptured;

  CapturePromotion(super.mover, super.newSquare, this.toBeCaptured);

  @override
  void act() {
    super.act();
    // return CapturePromotionEvent(mover, super.newSquare, toBeCaptured);
  }
}

class CompleteCapturePromotion extends Move {
  final Piece toBeCaptured;
  final Piece promotedTo;

  CompleteCapturePromotion(
      super.mover, super.newSquare, this.toBeCaptured, this.promotedTo);

  @override
  void act() {
    super.act();
    // return CompleteCapturePromotionEvent(mover, newSquare, toBeCaptured, promotedTo);
  }
}

class PromotionRequestController {
  final Pawn pawn;
  final Sink<PieceType> sink;
  final List<StreamController<PieceType>> streamControllers =
      List.empty(growable: true);
  final List<Stream<PieceType>> streams = List.empty(growable: true);
  final List<PromotionRequest> promotionRequests = List.empty(growable: true);
  static List<PieceType> pieceTypes = [
    PieceType.bishop,
    PieceType.knight,
    PieceType.rook,
    PieceType.queen
  ];

  static (PromotionRequestController, Stream<PieceType>) create(Pawn pawn) {
    StreamController<PieceType> streamController = StreamController();
    PromotionRequestController requestController =
        PromotionRequestController(pawn, streamController.sink);
    initController(requestController);
    requestController.resolve();
    return (requestController, streamController.stream);
  }

  PromotionRequestController(this.pawn, this.sink);
  //  {
  //   for (PieceType pieceType in pieceTypes) {
  //     StreamController<PieceType> streamController = StreamController();
  //     streamControllers.add(streamController);
  //     streams.add(streamController.stream);
  //     promotionRequests.add(PromotionRequest(pieceType, pawn.pieceColor, streamController.sink));
  //   }
  // }

  static initController(PromotionRequestController controller) {
    for (PieceType pieceType in pieceTypes) {
      StreamController<PieceType> streamController = StreamController();
      controller.streamControllers.add(streamController);
      controller.streams.add(streamController.stream);
      controller.promotionRequests.add(PromotionRequest(
          pieceType, controller.pawn.pieceColor, streamController.sink));
    }
  }

  void _closeStreams() {
    for (StreamController<PieceType> streamController in streamControllers) {
      streamController.close();
    }
  }

  void resolve() async {
    for (Stream<PieceType> stream in streams) {
      stream.listen((PieceType pieceType) {
        _closeStreams();
        sink.add(pieceType);
        sink.close();
      });
    }
  }
}

class PromotionRequest {
  final PieceType pieceType;
  final PieceColor pieceColor;
  Sink<PieceType> sink;

  PromotionRequest(this.pieceType, this.pieceColor, this.sink);

  void resolve() {
    sink.add(pieceType);
  }
}

enum EventType {
  moved,
  promoted,
  captured;
}

class MoveEvent {
  final Piece piece;
  final Square newSquare;
  final List<EventType> eventTypes = [EventType.moved];

  MoveEvent(this.piece, this.newSquare);
}

class CastleEvent extends MoveEvent {
  final Rook rook;
  final Square rookNewSquare;

  CastleEvent(super.piece, super.newSquare, this.rook, this.rookNewSquare);
}

class PromotionEvent extends MoveEvent {
  PromotionEvent(super.piece, super.newSquare) {
    eventTypes.add(EventType.promoted);
  }
}

class CompletePromotionEvent extends MoveEvent {
  PieceType promotedTo;
  CompletePromotionEvent(super.piece, super.newSquare, this.promotedTo) {
    eventTypes.add(EventType.promoted);
  }
}

class CaptureEvent extends MoveEvent {
  final Piece toBeCaptured;

  CaptureEvent(super.piece, super.newSquare, this.toBeCaptured) {
    eventTypes.add(EventType.captured);
  }
}

class CapturePromotionEvent extends PromotionEvent {
  Piece toBeCaptured;
  CapturePromotionEvent(super.piece, super.newSquare, this.toBeCaptured) {
    eventTypes.addAll([EventType.promoted, EventType.captured]);
  }
}

class CompleteCapturePromotionEvent extends MoveEvent {
  final Piece toBeCaptured;
  final PieceType promotedTo;

  CompleteCapturePromotionEvent(
      super.piece, super.newSquare, this.toBeCaptured, this.promotedTo) {
    eventTypes.addAll([EventType.promoted, EventType.captured]);
  }
}
