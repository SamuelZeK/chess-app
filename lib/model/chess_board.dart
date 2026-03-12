// part of "game.dart";
import "dart:math";

enum PathType {
  zero,
  straight,
  diagonal,
  hop,
  neither;
}

enum PieceColor {
  white("white", forwardAndRight: 1, backwardAndLeft: -1),
  black("black", forwardAndRight: -1, backwardAndLeft: 1);

  static const kingColumn = 4;
  static const queenColumn = 3;
  static const rookColumns = [0, 7];
  static const knightColumns = [1, 6];
  static const bishopColumns = [2, 5];

  const PieceColor(this.name,
      {required this.forwardAndRight, required this.backwardAndLeft});
  final int forwardAndRight;
  final int backwardAndLeft;
  final String name;

  int get forward => forwardAndRight;
  int get backward => backwardAndLeft;
  int get left => backwardAndLeft;
  int get right => forwardAndRight;
  int get pawnRow => (3.5 - 2.5 * forwardAndRight).round();
  int get bishopRow => (3.5 - 3.5 * forwardAndRight).round();
  int get knightRow => (3.5 - 3.5 * forwardAndRight).round();
  int get rookRow => (3.5 - 3.5 * forwardAndRight).round();
  int get queenRow => (3.5 - 3.5 * forwardAndRight).round();
  int get kingRow => (3.5 - 3.5 * forwardAndRight).round();
}

enum SquareColor {
  white,
  black;

  static SquareColor getSquareColor(Square square) =>
      (square.row + square.column).isEven ? black : white;
}

class Square {
  final int row;
  final int column;
  int get rank => row + 1;
  String get file => String.fromCharCode(97 + column);
  SquareColor get squareColor => SquareColor.getSquareColor(this);

  const Square(this.column, this.row);
}

class Board {
  final Square a1 = const Square(0, 0);
  final Square a2 = const Square(0, 1);
  final Square a3 = const Square(0, 2);
  final Square a4 = const Square(0, 3);
  final Square a5 = const Square(0, 4);
  final Square a6 = const Square(0, 5);
  final Square a7 = const Square(0, 6);
  final Square a8 = const Square(0, 7);
  final Square b1 = const Square(1, 0);
  final Square b2 = const Square(1, 1);
  final Square b3 = const Square(1, 2);
  final Square b4 = const Square(1, 3);
  final Square b5 = const Square(1, 4);
  final Square b6 = const Square(1, 5);
  final Square b7 = const Square(1, 6);
  final Square b8 = const Square(1, 7);
  final Square c1 = const Square(2, 0);
  final Square c2 = const Square(2, 1);
  final Square c3 = const Square(2, 2);
  final Square c4 = const Square(2, 3);
  final Square c5 = const Square(2, 4);
  final Square c6 = const Square(2, 5);
  final Square c7 = const Square(2, 6);
  final Square c8 = const Square(2, 7);
  final Square d1 = const Square(3, 0);
  final Square d2 = const Square(3, 1);
  final Square d3 = const Square(3, 2);
  final Square d4 = const Square(3, 3);
  final Square d5 = const Square(3, 4);
  final Square d6 = const Square(3, 5);
  final Square d7 = const Square(3, 6);
  final Square d8 = const Square(3, 7);
  final Square e1 = const Square(4, 0);
  final Square e2 = const Square(4, 1);
  final Square e3 = const Square(4, 2);
  final Square e4 = const Square(4, 3);
  final Square e5 = const Square(4, 4);
  final Square e6 = const Square(4, 5);
  final Square e7 = const Square(4, 6);
  final Square e8 = const Square(4, 7);
  final Square f1 = const Square(5, 0);
  final Square f2 = const Square(5, 1);
  final Square f3 = const Square(5, 2);
  final Square f4 = const Square(5, 3);
  final Square f5 = const Square(5, 4);
  final Square f6 = const Square(5, 5);
  final Square f7 = const Square(5, 6);
  final Square f8 = const Square(5, 7);
  final Square g1 = const Square(6, 0);
  final Square g2 = const Square(6, 1);
  final Square g3 = const Square(6, 2);
  final Square g4 = const Square(6, 3);
  final Square g5 = const Square(6, 4);
  final Square g6 = const Square(6, 5);
  final Square g7 = const Square(6, 6);
  final Square g8 = const Square(6, 7);
  final Square h1 = const Square(7, 0);
  final Square h2 = const Square(7, 1);
  final Square h3 = const Square(7, 2);
  final Square h4 = const Square(7, 3);
  final Square h5 = const Square(7, 4);
  final Square h6 = const Square(7, 5);
  final Square h7 = const Square(7, 6);
  final Square h8 = const Square(7, 7);
  List<Square> get squares => [
        a1,
        a2,
        a3,
        a4,
        a5,
        a6,
        a7,
        a8,
        b1,
        b2,
        b3,
        b4,
        b5,
        b6,
        b7,
        b8,
        c1,
        c2,
        c3,
        c4,
        c5,
        c6,
        c7,
        c8,
        d1,
        d2,
        d3,
        d4,
        d5,
        d6,
        d7,
        d8,
        e1,
        e2,
        e3,
        e4,
        e5,
        e6,
        e7,
        e8,
        f1,
        f2,
        f3,
        f4,
        f5,
        f6,
        f7,
        f8,
        g1,
        g2,
        g3,
        g4,
        g5,
        g6,
        g7,
        g8,
        h1,
        h2,
        h3,
        h4,
        h5,
        h6,
        h7,
        h8
      ];

  // Map<Square, Piece?> squarePieceMap = {};

  Board() {
    // squarePieceMap = Map.fromIterables(squares, List.filled(64, null));
  }

  Square? getSquare(int column, int row) {
    for (Square square in squares) {
      if (square.row == row && square.column == column) return square;
    }
    return null;
  }

  int diagonalDistance(Square square1, Square square2) {
    int verDis = square1.row - square2.row;
    int horDis = square1.column - square2.column;
    return max(horDis.abs(), verDis.abs());
  }

  inRange(int row, int column) {
    return List.generate(8, (i) => i).contains(row) &&
        List.generate(8, (i) => i).contains(column);
  }

  Square? fromPosition(Square square, int horizontal, int vertical) {
    if (!inRange(square.column + horizontal, square.row + vertical))
      return null;
    return getSquare(square.column + horizontal, square.row + vertical)!;
  }

  PathType pathType(square1, square2) {
    if (square1 == square2) return PathType.zero;
    int rowDistance = square1.row - square2.row;
    int columnDistance = square1.column - square2.column;
    if (rowDistance == columnDistance) return PathType.diagonal;
    if ([rowDistance, columnDistance].contains(0)) return PathType.straight;
    if (rowDistance.abs() + columnDistance.abs() == 3) return PathType.hop;
    return PathType.neither;
  }

  Square square(String position) =>
      getSquare(position.codeUnitAt(1) - 49, position.codeUnitAt(0) - 97)!;
}
