import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'firebase_options.dart';
import 'models/recipe.dart';
import 'models/user_account.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'services/auth_service.dart';
import 'services/firebase_auth_service.dart';
import 'state/cookbook_store.dart';
import 'theme/hearth_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  bool firebaseReady = false;
  if (kIsWeb || defaultTargetPlatform == TargetPlatform.iOS) {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      firebaseReady = true;
    } catch (_) {
      firebaseReady = false;
    }
  }
  runApp(HearthApp(useFirebase: firebaseReady));
}

class HearthApp extends StatefulWidget {
  const HearthApp({
    super.key,
    this.authService,
    this.store,
    this.useFirebase = false,
  });

  final AuthService? authService;
  final CookbookStore? store;
  final bool useFirebase;

  @override
  State<HearthApp> createState() => _HearthAppState();
}

class _HearthAppState extends State<HearthApp> {
  late final AuthService _authService;
  late final CookbookStore _store;
  final GlobalKey<ScaffoldMessengerState> _messengerKey = GlobalKey();
  bool _ownsAuthService = false;
  bool _ownsStore = false;
  String? _pendingInviteCode;
  String? _pendingRecipeFragment;

  @override
  void initState() {
    super.initState();
    if (widget.authService != null) {
      _authService = widget.authService!;
    } else if (widget.useFirebase) {
      _authService = FirebaseAuthService();
      _ownsAuthService = true;
    } else {
      _authService = LocalAuthService();
      _ownsAuthService = true;
    }

    if (widget.store != null) {
      _store = widget.store!;
    } else {
      _store = CookbookStore(useCloud: widget.useFirebase);
      _ownsStore = true;
    }

    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final fragment = Uri.base.fragment;
    if (fragment.contains('invite=')) {
      final code = CookbookStore.extractInviteCode(fragment);
      if (code.isNotEmpty) _pendingInviteCode = code;
    } else if (fragment.contains('recipe=')) {
      _pendingRecipeFragment = fragment;
    }

    await _authService.load();
    final user = _authService.currentUser;
    if (user != null) {
      await _loadUserWorkspace(user);
    } else {
      setState(() {});
    }
  }

  Future<void> _loadUserWorkspace(UserAccount user) async {
    await _store.load(
      userId: user.id,
      defaultKitchenName: user.firstName,
    );

    final invite = _pendingInviteCode;
    if (invite != null && invite.isNotEmpty) {
      _pendingInviteCode = null;
      final res = await _store.joinCookbookByInviteCode(invite);
      if (res.cookbook != null) {
        _messengerKey.currentState?.showSnackBar(
          SnackBar(content: Text('Joined shared cookbook "${res.cookbook!.name}"!')),
        );
      } else {
        _messengerKey.currentState?.showSnackBar(
          SnackBar(content: Text('Invite code $invite was not found.')),
        );
      }
    }

    final recipeFrag = _pendingRecipeFragment;
    if (recipeFrag != null && recipeFrag.isNotEmpty) {
      _pendingRecipeFragment = null;
      final decoded = Recipe.tryDecodeSharedPayload(recipeFrag);
      if (decoded != null) {
        final saved = await _store.saveRecipe(decoded.copyWith(id: ''));
        _messengerKey.currentState?.showSnackBar(
          SnackBar(content: Text('Imported shared recipe: "${saved.title}"')),
        );
      }
    }
  }

  Future<void> _handleSignOut() async {
    await _authService.signOut();
    await _store.clearActiveSession();
  }

  @override
  void dispose() {
    if (_ownsAuthService) _authService.dispose();
    if (_ownsStore) _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kin — Family Recipes',
      debugShowCheckedModeBanner: false,
      theme: HearthTheme.build(),
      scaffoldMessengerKey: _messengerKey,
      home: ListenableBuilder(
        listenable: Listenable.merge([_authService, _store]),
        builder: (context, _) {
          if (!_authService.isLoaded) {
            return _SplashView();
          }

          final user = _authService.currentUser;
          if (user == null) {
            return AuthScreen(
              authService: _authService,
              pendingInviteCode: _pendingInviteCode,
              onAuthenticated: _loadUserWorkspace,
            );
          }

          if (!_store.isLoaded || _store.currentUserId != user.id) {
            return _SplashView();
          }

          return HomeShell(
            store: _store,
            currentUser: user,
            onSignOut: _handleSignOut,
          );
        },
      ),
    );
  }
}

class _SplashView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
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
                'K',
                style: HearthTheme.serifDisplay(
                  fontSize: 32,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Kin', style: HearthTheme.serifDisplay(fontSize: 28)),
            const SizedBox(height: 6),
            Text(
              'Opening your kitchen…',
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
}
