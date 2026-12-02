import 'package:flutter/material.dart';

import '../theme.dart';

class SecondaryScreen extends StatelessWidget {
  const SecondaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Secondary Screen',
          style: AppText.bodyLarge.copyWith(color: Colors.white),
        ),
      ),
      body: const Center(
        child: Text('Secondary Screen', style: AppText.headline),
      ),
    );
  }
}
