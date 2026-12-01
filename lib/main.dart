import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'providers/navigation_provider.dart';
import 'screens/home_navigation_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FacultyNavigatorApp());
}

class FacultyNavigatorApp extends StatelessWidget {
  const FacultyNavigatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<NavigationProvider>(
      create: (_) => NavigationProvider()..initialize(),
      child: MaterialApp(
        title: 'Fakülte Bina İçi Navigasyon',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const HomeNavigationScreen(),
      ),
    );
  }
}
