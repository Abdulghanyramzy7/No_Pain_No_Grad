import 'package:flutter/material.dart';

class CoachingPendingScreen extends StatelessWidget {
  const CoachingPendingScreen({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'This coaching screen will be available after its files are merged.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
}
