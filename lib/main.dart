import 'package:material_ui/material_ui.dart';
import 'models/recipe.dart';
import 'screens/home_shell.dart';
import 'state/cookbook_store.dart';
import 'theme/hearth_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HearthApp());
}

class HearthApp extends StatefulWidget {
  const HearthApp({super.key});

  @override
  State<HearthApp> createState() => _HearthAppState();
}

class _HearthAppState extends State<HearthApp> {
  final CookbookStore _store = CookbookStore();
  final GlobalKey<ScaffoldMessengerState> _messengerKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _store.load();
    // Auto-import if launched via a shared recipe URL fragment (#recipe=...).
    final fragment = Uri.base.fragment;
    if (fragment.contains('recipe=')) {
      final decoded = Recipe.tryDecodeSharedPayload(fragment);
      if (decoded != null) {
        final saved = await _store.saveRecipe(decoded.copyWith(id: ''));
        _messengerKey.currentState?.showSnackBar(
          SnackBar(content: Text('Imported shared recipe: "${saved.title}"')),
        );
      }
    }
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hearth — Family Recipes',
      debugShowCheckedModeBanner: false,
      theme: HearthTheme.build(),
      scaffoldMessengerKey: _messengerKey,
      home: ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          if (!_store.isLoaded) {
            return Scaffold(
              backgroundColor: HearthColors.linen,
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: HearthColors.terracotta,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'H',
                        style: HearthTheme.serifDisplay(
                          fontSize: 32,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Hearth',
                      style: HearthTheme.serifDisplay(fontSize: 28),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Opening the family cookbook…',
                      style: HearthTheme.storyStyle(
                        fontSize: 14,
                        color: HearthColors.taupe,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          return HomeShell(store: _store);
        },
      ),
    );
  }
}
