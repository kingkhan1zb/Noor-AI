class NoorUser {
  const NoorUser({
    required this.uid,
    required this.email,
    required this.isDemo,
    required this.isAnonymous,
  });

  final String uid;
  final String email;
  final bool isDemo;
  final bool isAnonymous;

  String get displayName {
    if (isDemo) return 'Guest learner';
    if (email.isNotEmpty) return email.split('@').first;
    return 'Reader';
  }
}
