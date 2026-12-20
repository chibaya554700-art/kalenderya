import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'app_router.dart';
import 'core/theme.dart';
import 'firebase_options.dart';
import 'providers/auth_viewmodel.dart';
import 'providers/cart_viewmodel.dart';
import 'providers/customer_viewmodel.dart';
import 'providers/orders_viewmodel.dart';
import 'providers/seller_viewmodel.dart';
import 'services/app_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await AppRepository.instance.initialize();
  runApp(KalenderyaApp(router: buildAppRouter(AppRepository.instance)));
}

class KalenderyaApp extends StatelessWidget {
  const KalenderyaApp({super.key, required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: AppRepository.instance),
        ChangeNotifierProvider(
          create: (context) => AuthViewModel(context.read<AppRepository>()),
        ),
        ChangeNotifierProvider(
          create: (context) => CartViewModel(context.read<AppRepository>()),
        ),
        ChangeNotifierProvider(
          create: (context) => CustomerViewModel(context.read<AppRepository>()),
        ),
        ChangeNotifierProvider(
          create: (context) => OrdersViewModel(context.read<AppRepository>()),
        ),
        ChangeNotifierProvider(
          create: (context) => SellerViewModel(context.read<AppRepository>()),
        ),
      ],
      child: MaterialApp.router(
        title: 'Kalenderya',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: router,
      ),
    );
  }
}
