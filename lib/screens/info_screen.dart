import 'package:flutter/material.dart';

class InfoScreen extends StatelessWidget {
  const InfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: const [
                  SizedBox(height: 8),
                  Icon(Icons.water_drop_rounded,
                      size: 56, color: Color(0xFF007AFF)),
                  SizedBox(height: 12),
                  Text(
                    'Recomendación',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 8),
                  Divider(),
                  SizedBox(height: 8),
                  Text(
                    'La cantidad de agua recomendada diariamente puede variar según la edad, el clima, el nivel de actividad y otros factores. Sin embargo, la recomendación general es alrededor de 2 litros (8 vasos) al día para un adulto promedio.',
                    style: TextStyle(fontSize: 16, height: 1.4),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
