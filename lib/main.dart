import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'models/models.dart';
import 'services/providers.dart';
import 'services/services.dart';
import 'screens/screens.dart';
import 'widgets/widgets.dart';
import 'providers/providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 初始化服务
  await NotificationService().initialize();
  await CameraService.initialize();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => MonitorDeviceProvider()),
        ChangeNotifierProvider(create: (_) => MonitorStreamProvider()),
        ChangeNotifierProvider(create: (_) => MonitorEventProvider()),
        ChangeNotifierProvider(create: (_) => AppConfigProvider()),
        ChangeNotifierProvider(create: (_) => NotificationService()),
      ],
      child: MaterialApp(
        title: '监控应用',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          useMaterial3: true,
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
            elevation: 2,
          ),
          cardTheme: CardTheme(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('zh', 'CN'),
        ],
        home: const MainScreen(),
        onGenerateRoute: (settings) {
          switch (settings.name) {
            case '/deviceDetail':
              final device = settings.arguments as MonitorDevice;
              return MaterialPageRoute(
                builder: (context) => DeviceDetailScreen(device: device),
              );
            case '/monitorMode':
              return MaterialPageRoute(
                builder: (context) => const MonitorModeScreen(),
              );
            case '/monitorConfig':
              final device = settings.arguments as MonitorDevice?;
              return MaterialPageRoute(
                builder: (context) => MonitorConfigScreen(device: device),
              );
            case '/notifications':
              return MaterialPageRoute(
                builder: (context) => const NotificationScreen(),
              );
            case '/alertRules':
              return MaterialPageRoute(
                builder: (context) => const AlertRuleScreen(),
              );
            default:
              return MaterialPageRoute(
                builder: (context) => const MainScreen(),
              );
          }
        },
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const DeviceListScreen(),
    const MultiViewScreen(),
    const EventListScreen(),
    const NotificationScreen(),
    const SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.devices),
            label: '设备',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.grid_view),
            label: '多视图',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.event),
            label: '事件',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications),
            label: '通知',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: '设置',
          ),
        ],
      ),
    );
  }
}
