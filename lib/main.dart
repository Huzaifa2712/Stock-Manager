import 'package:flutter/material.dart';

import 'data.dart';
import 'ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  store.load();
  runApp(const StockApp());
}

class StockApp extends StatelessWidget {
  const StockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stock Manager',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kGreen),
        scaffoldBackgroundColor: kBg,
        cardTheme: const CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
        ),
        pageTransitionsTheme: const PageTransitionsTheme(builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        }),
      ),
      home: const Root(),
    );
  }
}

class Root extends StatefulWidget {
  const Root({super.key});

  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  final PageController _pc = PageController();
  int tab = 0;

  void goTab(int i) {
    setState(() => tab = i);
    _pc.animateToPage(
      i,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Live(builder: (ctx) {
      if (!store.loaded) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return Scaffold(
        body: Stack(
          children: [
            PageView(
              controller: _pc,
              onPageChanged: (i) => setState(() => tab = i),
              children: [
                HomeTab(onTab: goTab),
                const InventoryScreen(),
                const ReportsScreen(),
                const SettingsScreen(),
              ],
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: FloatingNav(index: tab, onChanged: goTab),
            ),
            Positioned(
              right: 16,
              bottom: 92,
              child: AskAiButton(onTap: () => showAssistant(ctx)),
            ),
          ],
        ),
      );
    });
  }
}
