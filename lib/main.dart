import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'dart:async';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nível Digital',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
      ),
      home: const NivelDigitalPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class NivelDigitalPage extends StatefulWidget {
  const NivelDigitalPage({super.key});

  @override
  State<NivelDigitalPage> createState() => _NivelDigitalPageState();
}

class _NivelDigitalPageState extends State<NivelDigitalPage> with WidgetsBindingObserver {
  // Variáveis para os valores do acelerômetro
  double _x = 0.0;
  double _y = 0.0;
  double _z = 0.0;
  
  // Posição da bolha (entre -1 e 1)
  double _bolhaX = 0.0;
  double _bolhaY = 0.0;
  
  // Mensagem de nivelamento
  String _mensagem = "Aguardando sensor...";
  Color _mensagemCor = Colors.grey;
  
  // Stream de escuta do acelerômetro
  StreamSubscription<AccelerometerEvent>? _acelerometroSubscription;
  
  // Controle de pause
  bool _ativo = true;

  @override
  void initState() {
    super.initState();
    // Observa o ciclo de vida do app (quando vai pra segundo plano)
    WidgetsBinding.instance.addObserver(this);
    _iniciarSensor();
  }

  void _iniciarSensor() {
    // Começa a escutar o acelerômetro
    _acelerometroSubscription = accelerometerEventStream().listen(
      (AccelerometerEvent evento) {
        if (!_ativo) return; // Se o app tá em background, ignora
        
        setState(() {
          // Valores do acelerômetro (em m/s²)
          _x = evento.x;
          _y = evento.y;
          _z = evento.z;
          
          // Converte aceleração em posição da bolha
          // Quanto mais inclinado, mais longe do centro
          _bolhaX = _x.clamp(-1.0, 1.0); // Limita entre -1 e 1
          _bolhaY = _y.clamp(-1.0, 1.0);
          
          // Verifica se está nivelado
          double nivel = _x.abs() + _y.abs();
          if (nivel < 0.5) {
            _mensagem = "✅ Nivelado!";
            _mensagemCor = Colors.green;
          } else if (nivel < 1.5) {
            _mensagem = "⚠️ Quase nivelado";
            _mensagemCor = Colors.orange;
          } else {
            _mensagem = "❌ Muito inclinado";
            _mensagemCor = Colors.red;
          }
        });
      },
      onError: (error) {
        print("Erro no sensor: $error");
        setState(() {
          _mensagem = "Erro: Sensor não disponível";
          _mensagemCor = Colors.red;
        });
      },
    );
  }

  // Quando o app vai para segundo plano
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused) {
      // App em background - pausa
      _ativo = false;
      _cancelarSensor();
    } else if (state == AppLifecycleState.resumed) {
      // App voltou - retoma
      _ativo = true;
      _iniciarSensor();
    }
  }

  void _cancelarSensor() {
    _acelerometroSubscription?.cancel();
    _acelerometroSubscription = null;
  }

  @override
  void dispose() {
    // Limpeza importante: cancela a escuta do sensor
    WidgetsBinding.instance.removeObserver(this);
    _cancelarSensor();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Nível Digital - Acelerômetro"),
        centerTitle: true,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // Card com valores do acelerômetro
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      "📊 VALORES DO ACELERÔMETRO",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildValorCard("X", _x.toStringAsFixed(2), Colors.red),
                        _buildValorCard("Y", _y.toStringAsFixed(2), Colors.green),
                        _buildValorCard("Z", _z.toStringAsFixed(2), Colors.blue),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Área do nível (bolha)
            Container(
              height: 300,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.amber[100],
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.brown, width: 4),
                boxShadow: const [
                  BoxShadow(blurRadius: 10, color: Colors.black26),
                ],
              ),
              child: Stack(
                children: [
                  // Linhas de centro
                  Center(
                    child: CustomPaint(
                      painter: _LinhasNivelPainter(),
                      size: const Size(300, 300),
                    ),
                  ),
                  
                  // Bolha que se move
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 100),
                    left: (_bolhaX + 1) / 2 * (300 - 50), // Converte -1..1 para posição
                    top: (_bolhaY + 1) / 2 * (300 - 50),
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: const BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(blurRadius: 8, color: Colors.black26),
                        ],
                      ),
                      child: const Center(
                        child: Icon(Icons.circle, color: Colors.white, size: 30),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Mensagem de orientação
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _mensagemCor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _mensagemCor),
              ),
              child: Column(
                children: [
                  Text(
                    _mensagem,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: _mensagemCor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Incline o celular para mover a bolha",
                    style: TextStyle(fontSize: 12),
                  ),
                  const Text(
                    "A bolha deve ficar no centro",
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Instruções
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.smartphone, size: 16),
                  SizedBox(width: 8),
                  Text(
                    "Use um CELULAR FÍSICO com acelerômetro\n"
                    "Emulador/web NÃO funcionam com sensores",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildValorCard(String label, String valor, Color cor) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cor),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: cor)),
          const SizedBox(height: 4),
          Text(valor, style: const TextStyle(fontSize: 18)),
          const Text("m/s²", style: TextStyle(fontSize: 10)),
        ],
      ),
    );
  }
}

// Pintor das linhas do nível (cruz e círculos)
class _LinhasNivelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.brown.withOpacity(0.5)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    
    final center = Offset(size.width / 2, size.height / 2);
    
    // Linha horizontal
    canvas.drawLine(
      Offset(0, center.dy),
      Offset(size.width, center.dy),
      paint,
    );
    
    // Linha vertical
    canvas.drawLine(
      Offset(center.dx, 0),
      Offset(center.dx, size.height),
      paint,
    );
    
    // Círculo central
    canvas.drawCircle(center, 20, paint);
    canvas.drawCircle(center, 40, paint);
    
    // Círculo externo
    canvas.drawCircle(center, 100, paint);
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}