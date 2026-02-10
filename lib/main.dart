import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:math';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Block Breaker Game',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const BlockBreakerGame(),
    );
  }
}

class BlockBreakerGame extends StatefulWidget {
  const BlockBreakerGame({super.key});

  @override
  State<BlockBreakerGame> createState() => _BlockBreakerGameState();
}

class _BlockBreakerGameState extends State<BlockBreakerGame> {
  static const double paddleWidth = 100.0;
  static const double paddleHeight = 15.0;
  static const double ballSize = 12.0;
  static const double blockWidth = 75.0;
  static const double blockHeight = 25.0;
  static const int blockRows = 5;
  static const int blockCols = 8;
  
  double paddleX = 0;
  double ballX = 0;
  double ballY = 0;
  double ballVelocityX = 3.0;
  double ballVelocityY = -3.0;
  List<Block> blocks = [];
  int score = 0;
  GameState gameState = GameState.playing;
  Timer? gameTimer;
  FocusNode focusNode = FocusNode();
  
  @override
  void initState() {
    super.initState();
    _startGameLoop();
  }
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _initializeGame();
  }
  
  void _initializeGame() {
    final screenSize = MediaQuery.of(context).size;
    paddleX = screenSize.width / 2 - paddleWidth / 2;
    ballX = screenSize.width / 2 - ballSize / 2;
    ballY = screenSize.height * 0.7;
    ballVelocityX = 3.0;
    ballVelocityY = -3.0;
    _createBlocks();
    score = 0;
    gameState = GameState.playing;
  }
  
  void _createBlocks() {
    blocks.clear();
    final colors = [
      Colors.red[400]!,
      Colors.orange[400]!,
      Colors.yellow[400]!,
      Colors.green[400]!,
      Colors.blue[400]!,
    ];
    
    for (int row = 0; row < blockRows; row++) {
      for (int col = 0; col < blockCols; col++) {
        blocks.add(Block(
          x: col * blockWidth + 50,
          y: row * blockHeight + 100,
          color: colors[row % colors.length],
          isDestroyed: false,
        ));
      }
    }
  }
  
  void _startGameLoop() {
    gameTimer?.cancel();
    gameTimer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (gameState == GameState.playing) {
        _updateGame();
      }
    });
  }
  
  void _updateGame() {
    final screenSize = MediaQuery.of(context).size;
    
    // Update ball position
    ballX += ballVelocityX;
    ballY += ballVelocityY;
    
    // Ball collision with walls
    if (ballX <= 0 || ballX >= screenSize.width - ballSize) {
      ballVelocityX = -ballVelocityX;
    }
    if (ballY <= 0) {
      ballVelocityY = -ballVelocityY;
    }
    
    // Ball fell off screen
    if (ballY >= screenSize.height) {
      _gameOver();
      return;
    }
    
    // Ball collision with paddle
    if (_checkPaddleCollision()) {
      ballVelocityY = -ballVelocityY.abs();
      // Add some spin based on where the ball hits the paddle
      final hitPosition = (ballX + ballSize / 2 - paddleX) / paddleWidth;
      ballVelocityX = 6.0 * (hitPosition - 0.5);
    }
    
    // Ball collision with blocks
    for (int i = 0; i < blocks.length; i++) {
      if (!blocks[i].isDestroyed && _checkBlockCollision(blocks[i])) {
        blocks[i].isDestroyed = true;
        score += 10;
        ballVelocityY = -ballVelocityY;
        
        // Check if all blocks are destroyed
        if (blocks.every((block) => block.isDestroyed)) {
          _gameWon();
          return;
        }
        break;
      }
    }
    
    setState(() {});
  }
  
  bool _checkPaddleCollision() {
    return ballY + ballSize >= MediaQuery.of(context).size.height - paddleHeight - 50 &&
           ballY + ballSize <= MediaQuery.of(context).size.height - 50 &&
           ballX + ballSize >= paddleX &&
           ballX <= paddleX + paddleWidth;
  }
  
  bool _checkBlockCollision(Block block) {
    return ballX < block.x + blockWidth &&
           ballX + ballSize > block.x &&
           ballY < block.y + blockHeight &&
           ballY + ballSize > block.y;
  }
  
  void _gameOver() {
    gameState = GameState.gameOver;
    gameTimer?.cancel();
    setState(() {});
  }
  
  void _gameWon() {
    gameState = GameState.won;
    gameTimer?.cancel();
    setState(() {});
  }
  
  void _restartGame() {
    _initializeGame();
    _startGameLoop();
  }
  
  void _movePaddle(double deltaX) {
    final screenSize = MediaQuery.of(context).size;
    setState(() {
      paddleX += deltaX;
      paddleX = paddleX.clamp(0.0, screenSize.width - paddleWidth);
    });
  }
  
  @override
  void dispose() {
    gameTimer?.cancel();
    focusNode.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A), // Dark navy background
      appBar: AppBar(
        title: const Text('ブロック崩しゲーム', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
      ),
      body: Focus(
        focusNode: focusNode,
        autofocus: true,
        onKeyEvent: (node, event) {
          if (gameState != GameState.playing) return KeyEventResult.ignored;
          
          if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
            _movePaddle(-15.0);
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
            _movePaddle(15.0);
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: GestureDetector(
          onPanUpdate: (details) {
            if (gameState == GameState.playing) {
              _movePaddle(details.delta.dx);
            }
          },
          onTapDown: (details) {
            if (gameState != GameState.playing) {
              _restartGame();
            }
          },
          child: Stack(
            children: [
              // Game canvas
              CustomPaint(
                size: Size.infinite,
                painter: GamePainter(
                  paddleX: paddleX,
                  paddleY: MediaQuery.of(context).size.height - paddleHeight - 50,
                  paddleWidth: paddleWidth,
                  paddleHeight: paddleHeight,
                  ballX: ballX,
                  ballY: ballY,
                  ballSize: ballSize,
                  blocks: blocks,
                  blockWidth: blockWidth,
                  blockHeight: blockHeight,
                ),
              ),
              
              // Score display
              Positioned(
                top: 20,
                right: 20,
                child: Text(
                  'スコア: $score',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              
              // Game over / won overlay
              if (gameState != GameState.playing)
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(30),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          gameState == GameState.gameOver ? 'ゲームオーバー' : 'クリア！',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          '最終スコア: $score',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                          ),
                        ),
                        const SizedBox(height: 30),
                        ElevatedButton(
                          onPressed: _restartGame,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue[400],
                            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                          ),
                          child: const Text(
                            '再スタート',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

enum GameState {
  playing,
  gameOver,
  won,
}

class Block {
  double x;
  double y;
  Color color;
  bool isDestroyed;
  
  Block({
    required this.x,
    required this.y,
    required this.color,
    required this.isDestroyed,
  });
}

class GamePainter extends CustomPainter {
  final double paddleX;
  final double paddleY;
  final double paddleWidth;
  final double paddleHeight;
  final double ballX;
  final double ballY;
  final double ballSize;
  final List<Block> blocks;
  final double blockWidth;
  final double blockHeight;
  
  GamePainter({
    required this.paddleX,
    required this.paddleY,
    required this.paddleWidth,
    required this.paddleHeight,
    required this.ballX,
    required this.ballY,
    required this.ballSize,
    required this.blocks,
    required this.blockWidth,
    required this.blockHeight,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    // Draw paddle
    final paddlePaint = Paint()
      ..color = Colors.blue[300]!
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(paddleX, paddleY, paddleWidth, paddleHeight),
        const Radius.circular(5),
      ),
      paddlePaint,
    );
    
    // Draw ball
    final ballPaint = Paint()
      ..color = Colors.yellow[400]!
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(ballX + ballSize / 2, ballY + ballSize / 2),
      ballSize / 2,
      ballPaint,
    );
    
    // Draw blocks
    for (final block in blocks) {
      if (!block.isDestroyed) {
        final blockPaint = Paint()
          ..color = block.color
          ..style = PaintingStyle.fill;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(block.x, block.y, blockWidth, blockHeight),
            const Radius.circular(3),
          ),
          blockPaint,
        );
      }
    }
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
