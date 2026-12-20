import 'package:flutter/material.dart';

import 'cloud.dart';
import 'group.dart';
import 'home_page.dart';
import 'inventory_page.dart';
import 'reports_page.dart';
import 'settings_page.dart';
import 'sheets.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await store.load();
  await initFirebase();
  await group.load().timeout(const Duration(seconds: 8), onTimeout: () {});
  runApp(const StockApp());
}

class StockApp extends StatelessWidget {
  const StockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stock Manager',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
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
  final PageController _pages = PageController();
  int _tab = 0;

  void _goTab(int i) {
    if (i == _tab) return;
    setState(() => _tab = i);
    _pages.animateToPage(
      i,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Live(builder: (ctx) {
      if (!store.loaded) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return Scaffold(
        body: PageView(
          controller: _pages,
          onPageChanged: (i) => setState(() => _tab = i),
          children: [
            HomePage(onTab: _goTab, onAi: () => showAssistant(ctx)),
            const InventoryScreen(),
            const ReportsScreen(),
            const SettingsScreen(),
          ],
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: FloatingNav(index: _tab, onChanged: _goTab),
          ),
        ),
        // Add item floats on Home and Inventory only.
        floatingActionButton: _tab <= 1
            ? FloatingActionButton.extended(
                backgroundColor: kPrimary,
                foregroundColor: Colors.white,
                elevation: 4,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add item', style: TextStyle(fontWeight: FontWeight.w700)),
                onPressed: () => showItemSheet(ctx),
              )
            : null,
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      );
    });
  }
}
