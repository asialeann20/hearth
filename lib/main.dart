import 'dart:async';
import 'package:app_links/app_links.dart';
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
  StreamSubscription<Uri>? _linkSub;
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

  String? _pendingSaveLinkUrl;

  void _captureIncomingLink(Uri uri) {
    final full = uri.toString();

    // iOS Shortcut / Share Sheet integration: kinrecipe://save?url=https://...
    if (uri.scheme.toLowerCase() == 'kinrecipe' && uri.host.toLowerCase() == 'save') {
      final rawUrl = uri.queryParameters['url'] ?? '';
      final extracted = Recipe.extractFirstUrl(rawUrl);
      if (extracted.isNotEmpty) {
        final rawTitle = uri.queryParameters['title'];
        if (_authService.currentUser != null && _store.isLoaded) {
          _store.saveRecipeLink(rawInput: extracted, title: rawTitle).then((saved) {
            if (saved != null) {
              _messengerKey.currentState?.showSnackBar(
                SnackBar(
                  content: Text('Saved "${saved.title}" to Have To Try It!'),
                ),
              );
            }
          });
        } else {
          _pendingSaveLinkUrl = extracted;
        }
      }
      return;
    }

    final inviteCode = CookbookStore.extractInviteCode(full);
    if (inviteCode.isNotEmpty) {
      if (_authService.currentUser != null && _store.isLoaded) {
        _store.joinCookbookByInviteCode(inviteCode).then((res) {
          if (res.cookbook != null) {
            _messengerKey.currentState?.showSnackBar(
              SnackBar(content: Text('Joined shared cookbook "${res.cookbook!.name}"!')),
            );
          } else {
            _messengerKey.currentState?.showSnackBar(
              SnackBar(content: Text('Invite code $inviteCode was not found.')),
            );
          }
        });
      } else {
        _pendingInviteCode = inviteCode;
      }
      return;
    }
    if (uri.fragment.contains('recipe=')) {
      _pendingRecipeFragment = uri.fragment;
    }
  }

  Future<void> _bootstrap() async {
    // Capture web URL fragment / query parameters (skip on native iOS where Uri.base is file:///).
    if (kIsWeb) {
      _captureIncomingLink(Uri.base);
    }

    // Also listen for iOS Universal Links & kinrecipe:// deep links.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      try {
        final appLinks = AppLinks();
        final initial = await appLinks.getInitialLink();
        if (initial != null) _captureIncomingLink(initial);
        _linkSub = appLinks.uriLinkStream.listen(_captureIncomingLink, onError: (_) {});
      } catch (_) {}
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

    final pendingLink = _pendingSaveLinkUrl;
    if (pendingLink != null && pendingLink.isNotEmpty) {
      _pendingSaveLinkUrl = null;
      final saved = await _store.saveRecipeLink(rawInput: pendingLink, autoFetch: true);
      if (saved != null) {
        _messengerKey.currentState?.showSnackBar(
          SnackBar(content: Text('Saved "${saved.title}" to Have To Try It!')),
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

  Future<String?> _handleDeleteAccount() async {
    final res = await _authService.deleteAccount();
    if (!res.success) return res.errorMessage;
    await _store.clearActiveSession();
    _messengerKey.currentState?.showSnackBar(
      const SnackBar(content: Text('Your Kin account has been deleted.')),
    );
    return null;
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    if (_ownsAuthService) _authService.dispose();
    if (_ownsStore) _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_authService, _store]),
      builder: (context, _) {
        final cfg = _store.themeConfig;
        final palette = cfg.palette;
        final paper = cfg.paper;
        return MaterialApp(
          title: 'Kin — Family Recipes',
          debugShowCheckedModeBanner: false,
          theme: HearthTheme.build(palette, paper, cfg.font, cfg.corners),
          scaffoldMessengerKey: _messengerKey,
          home: Builder(
            builder: (context) {
              if (!_authService.isLoaded) {
                return _SplashView(palette: palette, paper: paper);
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
                return _SplashView(palette: palette, paper: paper);
              }

              return HomeShell(
                store: _store,
                currentUser: user,
                onSignOut: _handleSignOut,
                onDeleteAccount: _handleDeleteAccount,
              );
            },
          ),
        );
      },
    );
  }
}

class _SplashView extends StatelessWidget {
  const _SplashView({required this.palette, required this.paper});

  final KinColorPalette palette;
  final KinPaperStyle paper;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: paper.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: palette.primary,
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
            Text(
              'Kin',
              style: HearthTheme.serifDisplay(fontSize: 28, color: paper.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              'Opening your kitchen…',
              style: HearthTheme.storyStyle(
                fontSize: 14,
                color: paper.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
