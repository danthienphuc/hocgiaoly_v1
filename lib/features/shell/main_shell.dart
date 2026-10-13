import 'package:flutter/material.dart';

import '../../core/age_group.dart';
import '../../core/app_state.dart';
import '../../core/demo.dart';
import '../encounter/encounter_screen.dart';
import '../explore/explore_hub.dart';
import '../home/home_screen.dart';
import '../learn/learn_hub.dart';
import '../pray/pray_hub.dart';
import '../rewards/garden_hub.dart';

/// Vỏ app: 5 tab ở thanh điều hướng dưới (vùng ngón cái trên điện thoại).
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  /// Cho phép màn khác chuyển tab (vd. Hôm nay → Học).
  static void goTo(BuildContext context, int index) =>
      context.findAncestorStateOfType<_MainShellState>()?._select(index);

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _index = Demo.initialTab.clamp(0, 4);
  late final _visited = <int>{_index};

  @override
  void initState() {
    super.initState();
    final open = Demo.openScreen;
    if (open != null) {
      Demo.openScreen = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => EncounterScreen(morning: open != 'evening')));
      });
    }
  }

  void _select(int i) {
    if (i == _index) return;
    setState(() {
      _index = i;
      _visited.add(i);
    });
  }

  @override
  Widget build(BuildContext context) {
    final group = AppState.i.group;
    final pages = <Widget>[
      const HomeScreen(),
      const LearnHubScreen(),
      const PrayHubScreen(),
      const ExploreHubScreen(),
      const GardenHubScreen(),
    ];
    return Scaffold(
      body: Stack(children: [
        for (var i = 0; i < pages.length; i++)
          // Chỉ dựng tab đã mở; tab ẩn giữ trạng thái nhưng không vẽ/không hoạt cảnh.
          if (_visited.contains(i))
            AnimatedOpacity(
              opacity: i == _index ? 1 : 0,
              duration: const Duration(milliseconds: 220),
              child: IgnorePointer(
                ignoring: i != _index,
                child: TickerMode(enabled: i == _index, child: Offstage(offstage: i != _index, child: pages[i])),
              ),
            ),
      ]),
      // Nhãn tab không phóng theo cỡ chữ của hồ sơ 🐑 (1,15×): "Cầu nguyện" sẽ xuống dòng trên máy 360dp.
      bottomNavigationBar: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.0,
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _select,
          destinations: [
            const NavigationDestination(icon: Text('🏡', style: TextStyle(fontSize: 22)), label: 'Hôm nay'),
            const NavigationDestination(icon: Text('📚', style: TextStyle(fontSize: 22)), label: 'Học'),
            const NavigationDestination(icon: Text('🙏', style: TextStyle(fontSize: 22)), label: 'Cầu nguyện'),
            const NavigationDestination(icon: Text('🧭', style: TextStyle(fontSize: 22)), label: 'Khám phá'),
            NavigationDestination(
              icon: Text(group == AgeGroup.monDe ? '🗺️' : '🍇', style: const TextStyle(fontSize: 22)),
              label: group.gardenTabLabel,
            ),
          ],
        ),
      ),
    );
  }
}
