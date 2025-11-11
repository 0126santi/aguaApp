import 'dart:math' as math;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/settings_service.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final user = auth.user;
    if (user == null) {
      return const Center(child: Text('No authenticated user'));
    }

    return const _HomeScreenContent();
  }
}

class _HomeScreenContent extends StatefulWidget {
  const _HomeScreenContent();

  @override
  State<_HomeScreenContent> createState() => _HomeScreenContentState();
}

class _HomeScreenContentState extends State<_HomeScreenContent>
    with SingleTickerProviderStateMixin {
  int _glasses = 0;
  static const int targetMl =
      2000; // Objetivo fijo: 2L, independientemente del tamaño del vaso

  late final AnimationController _animController;
  bool _loadingInitial = true;
  bool _online = true;
  final FirestoreService _fs = FirestoreService();

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));

    // load initial consumption for this user
    final String? initialUid = context.read<AuthService>().user?.uid;
    Future.microtask(() async {
      try {
        final uid = initialUid;
        if (uid != null) {
          final g = await _fs.getTodayGlasses(uid);
          if (mounted) {
            setState(() => _glasses = g);
          }
        }
      } catch (_) {
        // ignore
      } finally {
        if (mounted) {
          setState(() => _loadingInitial = false);
        }
      }
    });

    // check connectivity
    _updateOnline();
  }

  Future<void> _updateOnline() async {
    try {
      final res = await InternetAddress.lookup('example.com')
          .timeout(const Duration(seconds: 5));
      final ok = res.isNotEmpty && res[0].rawAddress.isNotEmpty;
      if (mounted) setState(() => _online = ok);
    } catch (_) {
      if (mounted) setState(() => _online = false);
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _addGlass() {
    // ensure online before doing optimistic update
    _addGlassImpl();
  }

  Future<void> _addGlassImpl() async {
    // Capture uid synchronously to avoid using BuildContext after await
    final uid = context.read<AuthService>().user?.uid;
    final glassMl = context.read<SettingsService>().glassMl;
    await _updateOnline();
    if (!_online) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No hay conexión. Reintenta cuando estés en línea.'),
          backgroundColor: Colors.orangeAccent,
        ));
      }
      return;
    }

    if (uid == null) return;
    final prev = _glasses;
    // Calcular máximo de vasos permitidos hasta llenar 2L (usar ceil para permitir el "último vaso" que completa a 2L)
    final maxGlasses = (targetMl / glassMl).ceil().clamp(1, 1000);
    setState(() {
      _glasses = math.min(_glasses + 1, maxGlasses);
    });
    _animController.forward(from: 0);
    // persist optimistically
    _fs
        .incrementGlasses(uid, 1, maxGlasses: maxGlasses, glassMl: glassMl)
        .catchError((e) {
      final msg = e?.toString() ?? 'Error desconocido';
      if (mounted) {
        setState(() => _glasses = prev);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('No se pudo guardar: $msg'),
          backgroundColor: Colors.redAccent,
        ));
      }
    });
  }

  void _reset() {
    final auth = context.read<AuthService>();
    final uid = auth.user?.uid;
    if (uid == null) return;
    setState(() => _glasses = 0);
    _fs.resetToday(uid).catchError((e) {
      final msg = e?.toString() ?? 'Error desconocido';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('No se pudo resetear: $msg'),
          backgroundColor: Colors.redAccent,
        ));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final user = auth.user;
    if (user == null) {
      return const Center(child: Text('No authenticated user'));
    }

    final settings = context.watch<SettingsService>();
    final rawMl = (_glasses * settings.glassMl);
    final currentMl = rawMl.clamp(0, targetMl);
    final percent = (currentMl / targetMl).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 24),
          Expanded(
            child: Center(
              child: _loadingInitial
                  ? const CircularProgressIndicator()
                  : BottleWidget(fillPercent: percent, anim: _animController),
            ),
          ),
          const SizedBox(height: 12),
          // Show volume in liters
          Text(
            '${(currentMl / 1000).toStringAsFixed(2)} L de ${(targetMl / 1000).toStringAsFixed(2)} L',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontSize: 18, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FilledButton.icon(
                  onPressed:
                      (_online && currentMl < targetMl && !_loadingInitial)
                          ? _addGlass
                          : null,
                  icon: const Icon(Icons.local_drink),
                  label: const Text('Agregar vaso')),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class BottleWidget extends StatelessWidget {
  final double fillPercent;
  final AnimationController anim;

  const BottleWidget(
      {super.key, required this.fillPercent, required this.anim});

  @override
  Widget build(BuildContext context) {
    const double bottleWidth = 160.0;
    const double bottleHeight = 360.0;
    return SizedBox(
      width: bottleWidth,
      height: bottleHeight,
      child: AnimatedBuilder(
        animation: anim,
        builder: (context, child) {
          return CustomPaint(
            size: Size(bottleWidth, bottleHeight),
            painter: _BottlePainter(
              fillPercent: fillPercent,
              capColor: const Color(0xFF00C4B4),
              waterColor: Colors.lightBlueAccent.withOpacity(0.95),
              wavePhase: anim.value * 2 * math.pi,
              animProgress: anim.value,
            ),
          );
        },
      ),
    );
  }
}

class _BottlePainter extends CustomPainter {
  final double fillPercent;
  final Color capColor;
  final Color waterColor;
  final double wavePhase;
  final double animProgress;

  _BottlePainter({
    required this.fillPercent,
    required this.capColor,
    required this.waterColor,
    required this.wavePhase,
    required this.animProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = Colors.blueGrey
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()..style = PaintingStyle.fill;

    final rect = Rect.fromLTWH(size.width * 0.2, size.height * 0.08,
        size.width * 0.6, size.height * 0.82);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(20));

    final waterHeight = rect.height * fillPercent.clamp(0.0, 1.0);
    final waterTop = rect.bottom - waterHeight;
    final waterRect =
        Rect.fromLTWH(rect.left, waterTop, rect.width, waterHeight);

    canvas.save();
    canvas.clipRRect(rrect);

    final bool isFull = fillPercent >= 0.999; // evita hueco superior al 100%
    final grad = Rect.fromLTWH(
        waterRect.left, waterRect.top, waterRect.width, waterRect.height);
    fillPaint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [waterColor.withOpacity(0.9), waterColor.withOpacity(1.0)],
    ).createShader(grad);

    if (isFull) {
      // Cuando está lleno, dibuja un rectángulo sólido sin onda
      canvas.drawRect(waterRect, fillPaint);
    } else {
      final Path wavePath = Path();
      final double left = waterRect.left;
      final double right = waterRect.right;
      final int steps = 40;
      final double width = waterRect.width;
      // Reduce la amplitud y desvanece la onda cerca del 100%
      double amplitude = math.max(2.0, 8.0 * (1 - fillPercent));
      // Factor que baja a 0 en el último 2% (0.98 -> 1.0)
      final double nearFullFactor =
          ((1.0 - fillPercent) / 0.02).clamp(0.0, 1.0);
      amplitude *= nearFullFactor;
      // Desvanece adicionalmente durante la animación del último vaso
      if (fillPercent >= 0.98) {
        amplitude *= (1.0 - animProgress).clamp(0.0, 1.0);
      }

      // Si la amplitud ya es casi nula, dibuja plano
      if (amplitude < 0.5) {
        canvas.drawRect(waterRect, fillPaint);
        canvas.restore();
        canvas.drawRRect(rrect, stroke);
        final capRect = Rect.fromLTWH(
            size.width * 0.36, 0, size.width * 0.28, size.height * 0.08);
        final capR = RRect.fromRectAndRadius(capRect, const Radius.circular(6));
        final capPaint = Paint()..color = capColor;
        canvas.drawRRect(capR, capPaint);
        canvas.drawRRect(capR, stroke);
        return;
      }
      for (int i = 0; i <= steps; i++) {
        final t = i / steps;
        final x = left + t * width;
        final dx = t * 2 * math.pi;
        final y = waterRect.top + amplitude * math.sin(dx + wavePhase);
        if (i == 0) {
          wavePath.moveTo(x, y);
        } else {
          wavePath.lineTo(x, y);
        }
      }
      wavePath.lineTo(right, waterRect.bottom);
      wavePath.lineTo(left, waterRect.bottom);
      wavePath.close();

      canvas.drawPath(wavePath, fillPaint);
    }
    canvas.restore();

    canvas.drawRRect(rrect, stroke);

    final capRect = Rect.fromLTWH(
        size.width * 0.36, 0, size.width * 0.28, size.height * 0.08);
    final capR = RRect.fromRectAndRadius(capRect, const Radius.circular(6));
    final capPaint = Paint()..color = capColor;
    canvas.drawRRect(capR, capPaint);
    canvas.drawRRect(capR, stroke);
  }

  @override
  bool shouldRepaint(covariant _BottlePainter oldDelegate) {
    return oldDelegate.fillPercent != fillPercent ||
        oldDelegate.capColor != capColor ||
        oldDelegate.waterColor != waterColor ||
        oldDelegate.wavePhase != wavePhase ||
        oldDelegate.animProgress != animProgress;
  }
}
