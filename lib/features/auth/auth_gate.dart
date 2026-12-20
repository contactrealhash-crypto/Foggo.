import 'package:flutter/material.dart';

/// Represents the high-level state of the provider-neutral authentication gate.
enum AuthGateStatus {
  loading,
  authenticated,
  unauthenticated,
  configurationNeeded,
  error,
}

/// Provider-neutral authenticated user session metadata.
///
/// Intentionally excludes raw bearer tokens from UI-facing state.
@immutable
class AuthSession {
  const AuthSession({
    required this.subject,
    this.displayName,
    this.email,
    this.issuer,
    this.expiresAt,
  });

  /// Stable subject identifier (for example, OIDC `sub` claim).
  final String subject;

  /// Optional human-readable display name.
  final String? displayName;

  /// Optional email address associated with the session.
  final String? email;

  /// Optional identity provider issuer URI.
  final String? issuer;

  /// Optional UTC expiration timestamp for the current session.
  final DateTime? expiresAt;

  bool get isExpired {
    final expiry = expiresAt;
    if (expiry == null) {
      return false;
    }
    return DateTime.now().toUtc().isAfter(expiry.toUtc());
  }
}

/// Result returned by an injected [AuthSessionLookup].
@immutable
class AuthSessionSnapshot {
  const AuthSessionSnapshot._({
    required this.status,
    this.session,
    this.message,
  });

  factory AuthSessionSnapshot.authenticated(AuthSession session) {
    return AuthSessionSnapshot._(
      status: AuthGateStatus.authenticated,
      session: session,
    );
  }

  factory AuthSessionSnapshot.unauthenticated({String? reason}) {
    return AuthSessionSnapshot._(
      status: AuthGateStatus.unauthenticated,
      message: reason,
    );
  }

  factory AuthSessionSnapshot.configurationNeeded({required String reason}) {
    return AuthSessionSnapshot._(
      status: AuthGateStatus.configurationNeeded,
      message: reason,
    );
  }

  factory AuthSessionSnapshot.error({required String message}) {
    return AuthSessionSnapshot._(
      status: AuthGateStatus.error,
      message: message,
    );
  }

  final AuthGateStatus status;
  final AuthSession? session;
  final String? message;
}

/// Injected asynchronous session lookup function.
typedef AuthSessionLookup = Future<AuthSessionSnapshot> Function();

/// Optional provider-neutral callback invoked when the user requests sign-in.
typedef AuthSignInCallback = Future<void> Function();

/// Provider-neutral authentication gate for FOGGO Flutter Web.
///
/// Uses an injected [sessionLookup] to determine whether a valid session exists
/// and renders explicit, honest states when the user is unauthenticated or when
/// OIDC authentication is not yet configured on the backend.
class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.sessionLookup,
    required this.authenticatedBuilder,
    this.onSignInRequested,
    this.backendEndpoint = 'https://foggo-api.foggo-ai.workers.dev',
    this.loadingBuilder,
    this.unauthenticatedBuilder,
    this.configurationNeededBuilder,
    this.errorBuilder,
  });

  /// Injected session lookup invoked on mount and when the user retries.
  final AuthSessionLookup sessionLookup;

  /// Builder for the protected application content once authenticated.
  final Widget Function(BuildContext context, AuthSession session)
      authenticatedBuilder;

  /// Optional sign-in trigger. When omitted, no fake OAuth action is offered.
  final AuthSignInCallback? onSignInRequested;

  /// Backend API base URL displayed in configuration diagnostics.
  final String backendEndpoint;

  /// Optional custom builder for the loading state.
  final WidgetBuilder? loadingBuilder;

  /// Optional custom builder for the unauthenticated state.
  final Widget Function(
    BuildContext context,
    String? reason,
    VoidCallback retry,
  )? unauthenticatedBuilder;

  /// Optional custom builder for the configuration-needed state.
  final Widget Function(
    BuildContext context,
    String reason,
    VoidCallback retry,
  )? configurationNeededBuilder;

  /// Optional custom builder for the error state.
  final Widget Function(
    BuildContext context,
    String message,
    VoidCallback retry,
  )? errorBuilder;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  AuthSessionSnapshot? _snapshot;
  bool _isLoading = true;
  bool _isSigningIn = false;
  int _lookupGeneration = 0;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  @override
  void didUpdateWidget(covariant AuthGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sessionLookup != widget.sessionLookup) {
      _checkSession();
    }
  }

  Future<void> _checkSession() async {
    final generation = ++_lookupGeneration;
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final result = await widget.sessionLookup();
      if (!mounted || generation != _lookupGeneration) {
        return;
      }

      if (result.status == AuthGateStatus.authenticated &&
          (result.session == null || result.session!.isExpired)) {
        setState(() {
          _snapshot = AuthSessionSnapshot.unauthenticated(
            reason: 'Your session has expired. Please sign in again.',
          );
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _snapshot = result;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted || generation != _lookupGeneration) {
        return;
      }
      setState(() {
        _snapshot = AuthSessionSnapshot.error(
          message: 'Unable to verify authentication status.',
        );
        _isLoading = false;
      });
    }
  }

  Future<void> _handleSignIn() async {
    final callback = widget.onSignInRequested;
    if (callback == null || _isSigningIn) {
      return;
    }

    setState(() {
      _isSigningIn = true;
    });

    try {
      await callback();
      if (!mounted) {
        return;
      }
      await _checkSession();
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _snapshot = AuthSessionSnapshot.error(
          message: 'Sign-in could not be completed. Please try again.',
        );
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSigningIn = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return widget.loadingBuilder?.call(context) ??
          const _AuthGateScaffold(
            icon: Icons.lock_clock_outlined,
            title: 'Checking session',
            description:
                'Verifying whether an authenticated FOGGO session is available.',
            child: Semantics(
              label: 'Checking authentication session',
              child: CircularProgressIndicator(),
            ),
          );
    }

    final snapshot = _snapshot;
    if (snapshot == null) {
      return _buildErrorState(
        context,
        'Authentication state is unavailable.',
      );
    }

    switch (snapshot.status) {
      case AuthGateStatus.loading:
        return widget.loadingBuilder?.call(context) ??
            const _AuthGateScaffold(
              icon: Icons.lock_clock_outlined,
              title: 'Checking session',
              description:
                  'Verifying whether an authenticated FOGGO session is available.',
              child: Semantics(
                label: 'Checking authentication session',
                child: CircularProgressIndicator(),
              ),
            );
      case AuthGateStatus.authenticated:
        final session = snapshot.session;
        if (session == null) {
          return _buildUnauthenticatedState(
            context,
            'No active session was returned.',
          );
        }
        return widget.authenticatedBuilder(context, session);
      case AuthGateStatus.unauthenticated:
        return _buildUnauthenticatedState(context, snapshot.message);
      case AuthGateStatus.configurationNeeded:
        final reason = snapshot.message ??
            'OIDC authentication is not yet configured for ${widget.backendEndpoint}.';
        return widget.configurationNeededBuilder?.call(
              context,
              reason,
              _checkSession,
            ) ??
            _AuthGateScaffold(
              icon: Icons.settings_suggest_outlined,
              title: 'Authentication configuration required',
              description: reason,
              details:
                  'Protected FOGGO APIs require a valid OIDC JWT from a configured identity provider. '
                  'No local or simulated OAuth bypass is enabled.',
              actions: [
                FilledButton.icon(
                  onPressed: _checkSession,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Recheck configuration'),
                ),
              ],
            );
      case AuthGateStatus.error:
        return _buildErrorState(
          context,
          snapshot.message ?? 'Unable to verify authentication status.',
        );
    }
  }

  Widget _buildUnauthenticatedState(BuildContext context, String? reason) {
    final customBuilder = widget.unauthenticatedBuilder;
    if (customBuilder != null) {
      return customBuilder(context, reason, _checkSession);
    }

    final hasSignIn = widget.onSignInRequested != null;
    final description = reason ??
        'Sign in with a configured identity provider to access your FOGGO cloud drive.';

    return _AuthGateScaffold(
      icon: Icons.lock_outline,
      title: 'Sign-in required',
      description: description,
      details: hasSignIn
          ? null
          : 'No identity provider sign-in handler is currently connected in this build.',
      actions: [
        if (hasSignIn)
          FilledButton.icon(
            onPressed: _isSigningIn ? null : _handleSignIn,
            icon: _isSigningIn
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.login),
            label: Text(_isSigningIn ? 'Signing in...' : 'Sign in'),
          ),
        OutlinedButton.icon(
          onPressed: _isSigningIn ? null : _checkSession,
          icon: const Icon(Icons.refresh),
          label: const Text('Retry session check'),
        ),
      ],
    );
  }

  Widget _buildErrorState(BuildContext context, String message) {
    final customBuilder = widget.errorBuilder;
    if (customBuilder != null) {
      return customBuilder(context, message, _checkSession);
    }

    return _AuthGateScaffold(
      icon: Icons.error_outline,
      title: 'Authentication check failed',
      description: message,
      actions: [
        FilledButton.icon(
          onPressed: _checkSession,
          icon: const Icon(Icons.refresh),
          label: const Text('Retry'),
        ),
      ],
    );
  }
}

class _AuthGateScaffold extends StatelessWidget {
  const _AuthGateScaffold({
    required this.icon,
    required this.title,
    required this.description,
    this.details,
    this.child,
    this.actions = const <Widget>[],
  });

  final IconData icon;
  final String title;
  final String description;
  final String? details;
  final Widget? child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                elevation: 1,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.center,
                        child: Icon(
                          icon,
                          size: 40,
                          color: colorScheme.primary,
                          semanticLabel: title,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        description,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      if (details != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          details!,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (child != null) ...[
                        const SizedBox(height: 24),
                        Center(child: child),
                      ],
                      if (actions.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 12,
                          runSpacing: 12,
                          children: actions,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}