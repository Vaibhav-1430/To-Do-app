/// Future-ready role system. Gating hooks exist now; monetization/admin flows
/// are wired to this so they can light up without re-architecting.
enum Role { user, premiumUser, admin, developer }

extension RoleX on Role {
  String get key => name;
  String get label {
    switch (this) {
      case Role.user:
        return 'User';
      case Role.premiumUser:
        return 'Premium';
      case Role.admin:
        return 'Admin';
      case Role.developer:
        return 'Developer';
    }
  }

  static Role fromKey(String? k) =>
      Role.values.firstWhere((r) => r.name == k, orElse: () => Role.user);
}

/// A capability that may be gated by role (extend as features are added).
enum Feature {
  autonomousExecution,
  unlimitedAiRequests,
  externalIntegrations,
  advancedAnalytics,
  adminDashboard,
  developerTools,
}

/// The current user's role + entitlement checks. Injected, so tests and future
/// server-driven entitlements can override it.
class RoleContext {
  final Role role;
  const RoleContext(this.role);

  static const defaultContext = RoleContext(Role.user);

  bool can(Feature feature) {
    switch (feature) {
      case Feature.autonomousExecution:
      case Feature.externalIntegrations:
      case Feature.advancedAnalytics:
        // Free tier gets the core AI product; these are premium-gated in the
        // architecture (currently open — flip when monetization ships).
        return true;
      case Feature.unlimitedAiRequests:
        return role == Role.premiumUser ||
            role == Role.admin ||
            role == Role.developer;
      case Feature.adminDashboard:
        return role == Role.admin || role == Role.developer;
      case Feature.developerTools:
        return role == Role.developer;
    }
  }
}
