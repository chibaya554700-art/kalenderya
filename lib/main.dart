import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const KalenderyaApp());
}

class KalenderyaApp extends StatelessWidget {
  const KalenderyaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kalenderya',
      theme: ThemeData(colorSchemeSeed: Colors.orange, useMaterial3: true),
      home: Scaffold(
        appBar: AppBar(title: const Text('Kalenderya')),
        body: Center(
          child: ElevatedButton(
            onPressed: () async {
              try {
                await FirebaseFirestore.instance
                    .collection('_test')
                    .add({'hello': 'world'});
                debugPrint('Write succeeded');
              } catch (e) {
                debugPrint('Firestore error: $e');
              }
            },
            child: const Text('Test Firestore'),
          ),
        ),
      ),
    );
  }
}