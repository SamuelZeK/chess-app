import "package:chess/model/pieces.dart";
import "package:chess/model/chess_board.dart";

enum PieceTheme {
  pieceTheme1(pieceThemeName: 'piece_theme1');
  // whitePawnImage: 'assets/',
  // whiteBishopImage: '',
  // whiteKnightImage: '',
  // whiteRookImage: '',
  // whiteQueenImage: '',
  // whiteKingImage: '',
  // blackPawnImage: '',
  // blackBishopImage: '',
  // blackKnightImage: '',
  // blackRookImage: '',
  // blackQueenImage: '',
  // blackKingImage: ''

  final String pieceThemeName;
  // final String whitePawnImage;
  // final String whiteBishopImage;
  // final String whiteKnightImage;
  // final String whiteRookImage;
  // final String whiteQueenImage;
  // final String whiteKingImage;
  // final String blackPawnImage;
  // final String blackBishopImage;
  // final String blackKnightImage;
  // final String blackRookImage;
  // final String blackQueenImage;
  // final String blackKingImage;
  const PieceTheme({required this.pieceThemeName});
  // required this.whitePawnImage,
  // required this.whiteBishopImage,
  // required this.whiteKnightImage,
  // required this.whiteRookImage,
  // required this.whiteQueenImage,
  // required this.whiteKingImage,
  // required this.blackPawnImage,
  // required this.blackBishopImage,
  // required this.blackKnightImage,
  // required this.blackRookImage,
  // required this.blackQueenImage,
  // required this.blackKingImage

  // static Map<PieceColor, String> pieceColorNameMap = {PieceColor.black};

  String getImage(Piece piece) =>
      "assets/pieces/$pieceThemeName/${piece.pieceColor.name}/${piece.pieceType.name}.png";

  String getImageForPiece(PieceColor pieceColor, PieceType pieceType) =>
      "assets/pieces/$pieceThemeName/${pieceColor.name}/${pieceType.name}.png";
  // {
  // switch (piece.pieceType) {
  //   case PieceType.pawn:
  //     return piece.pieceColor == PieceColor.white
  //         ? whitePawnImage
  //         : blackPawnImage;
  //   case PieceType.bishop:
  //     return piece.pieceColor == PieceColor.white
  //         ? whiteBishopImage
  //         : blackBishopImage;
  //   case PieceType.knight:
  //     return piece.pieceColor == PieceColor.white
  //         ? whiteKnightImage
  //         : blackKnightImage;
  //   case PieceType.rook:
  //     return piece.pieceColor == PieceColor.white
  //         ? whiteRookImage
  //         : blackRookImage;
  //   case PieceType.queen:
  //     return piece.pieceColor == PieceColor.white
  //         ? whiteQueenImage
  //         : blackQueenImage;
  //   case PieceType.king:
  //     return piece.pieceColor == PieceColor.white
  //         ? whiteKingImage
  //         : blackKingImage;
  // }
  // }
}

enum BoardTheme {
  boardTheme1(blackSquareImage: 0xff964d22, whiteSquareImage: 0xffeedc97);

  final int whiteSquareImage;
  final int blackSquareImage;
  const BoardTheme(
      {required this.whiteSquareImage, required this.blackSquareImage});

  int getSquare(Square square) => square.squareColor == SquareColor.white
      ? whiteSquareImage
      : blackSquareImage;
}

class GameTheme {
  final PieceTheme pieceTheme;
  final BoardTheme boardTheme;

  int get whiteSquareImage => boardTheme.whiteSquareImage;
  int get blackSquareImage => boardTheme.blackSquareImage;

  String piece(Piece piece) => pieceTheme.getImage(piece);

  String pieceFromType(PieceColor pieceColor, PieceType pieceType) =>
      pieceTheme.getImageForPiece(pieceColor, pieceType);

  int square(Square square) => boardTheme.getSquare(square);

  const GameTheme._({required this.pieceTheme, required this.boardTheme});
  const GameTheme()
      : this._(
            pieceTheme: PieceTheme.pieceTheme1,
            boardTheme: BoardTheme.boardTheme1);
}
