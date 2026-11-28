import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app_services.dart';
import 'core/core.dart';
import 'core/localization/language_cubit.dart';
import 'features/admin/data/admin_service.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/cart/cubit/cart_cubit.dart';
import 'features/cart/data/cart_service.dart';
import 'features/catalog/cubit/catalog_cubits.dart';
import 'features/catalog/data/catalog_service.dart';
import 'features/notifications/data/notifications_cubit.dart';
import 'features/orders/data/order_service.dart';
import 'features/orders/data/orders_cubit.dart';
import 'features/profile/data/addresses_cubit.dart';
import 'features/profile/data/user_service.dart';
import 'features/profile/data/wallet_cubit.dart';
import 'features/services/aba_payment_service.dart';
import 'features/shell/admin_shell.dart';
import 'features/shell/customer_shell.dart';
import 'features/splash/splash_screen.dart';
import 'features/wishlist/presentation/wishlist_cubit.dart';

class App extends StatelessWidget {
  const App({super.key, required this.services});
  final AppServices services;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<ApiClient>.value(value: services.api),
        RepositoryProvider<CatalogService>.value(value: services.catalog),
        RepositoryProvider<CartService>.value(value: services.cart),
        RepositoryProvider<OrderService>.value(value: services.orders),
        RepositoryProvider<UserService>.value(value: services.users),
        RepositoryProvider<AdminService>.value(value: services.admin),
        RepositoryProvider<AbaPaymentService>.value(value: services.abaPayment),
      ],
      child: BlocProvider(
        create: (_) => AuthBloc(services.auth, services.api.onUnauthorized)..add(const AuthStarted()),
        child: MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => LanguageCubit()),
            BlocProvider(create: (_) => NotificationsCubit()),
            BlocProvider(create: (_) => WalletCubit()),
            BlocProvider(create: (c) => HomeCubit(c.read<CatalogService>())..load()),
            BlocProvider(create: (c) => CategoriesCubit(c.read<CatalogService>())..load()),
            BlocProvider(create: (c) => CartCubit(c.read<CartService>())..load()),
            BlocProvider(create: (c) => WishlistCubit(c.read<UserService>())..load()),
            BlocProvider(create: (c) => AddressesCubit(c.read<UserService>())..load()),
            BlocProvider(create: (c) => OrdersCubit(c.read<OrderService>())..load()),
          ],
          child: const _AppView(),
        ),
      ),
    );
  }
}

class _AppView extends StatelessWidget {
  const _AppView();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VM24 Online Mart',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F8F2),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF143D2B),
          primary: const Color(0xFF143D2B),
          secondary: const Color(0xFF39A85A),
          tertiary: const Color(0xFFC7F36A),
          surface: const Color(0xFFF7F8F2),
          error: const Color(0xFFB42318),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF7F8F2),
          foregroundColor: Color(0xFF1E2D24),
          surfaceTintColor: Colors.transparent,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          margin: EdgeInsets.zero,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFFE2E8E1))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFFE2E8E1))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFF39A85A), width: 1.5)),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF143D2B),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            minimumSize: const Size(48, 48),
          ),
        ),
        textTheme: ThemeData.light().textTheme.apply(
          bodyColor: const Color(0xFF1E2D24),
          displayColor: const Color(0xFF1E2D24),
        ),
      ),
      home: BlocBuilder<AuthBloc, AuthState>(
        buildWhen: (a, b) => a.status != b.status || a.user?.isAdmin != b.user?.isAdmin,
        builder: (context, state) {
          switch (state.status) {
            case AuthStatus.unknown:
              return const SplashScreen();
            case AuthStatus.unauthenticated:
              return const CustomerShell();
            case AuthStatus.authenticated:
              return state.user!.isAdmin ? const AdminShell() : const CustomerShell();
          }
        },
      ),
    );
  }
}
