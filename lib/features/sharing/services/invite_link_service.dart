/// Service for generating Play Store invite links, viral challenge invitations, and share messages.
class InviteLinkService {
  static const String packageName = 'com.aura.tracker.personal_tracker_mobile';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=$packageName';

  static const String appDescription =
      'Build daily habits, track your fitness streaks, climb the hunter ranks, '
      'and compete with friends on E-Ranker.';

  /// Returns the official Google Play Store link for E-Ranker.
  static String buildInviteUrl(String referralCode) {
    return playStoreUrl;
  }

  /// Returns the official Google Play Store link for 1-on-1 challenges.
  static String buildChallengeUrl({
    required String referralCode,
    required String exercise,
    required int targetReps,
    required String challengerName,
    String? area,
  }) {
    return playStoreUrl;
  }

  /// Formats an engaging invite message with description, referral code, and Play Store link.
  static String buildInviteMessage({
    required String referralCode,
    required String displayName,
    String? area,
  }) {
    final cleanCode = referralCode.trim().toUpperCase();
    final territory = (area != null && area.isNotEmpty) ? area : 'the Global Arena';

    return '⚔️ Join me on E-Ranker!\n\n'
        '$appDescription\n\n'
        'I am competing from $territory. Use my referral code "$cleanCode" '
        'when you sign up to unlock the hunter rank system.\n\n'
        '📲 Download on Google Play:\n$playStoreUrl';
  }

  /// Formats a 1-on-1 direct challenge message to beat a specific score.
  static String buildChallengeMessage({
    required String referralCode,
    required String challengerName,
    required String exercise,
    required int reps,
    String? area,
  }) {
    final cleanCode = referralCode.trim().toUpperCase();
    final exerciseLabel = exercise.toLowerCase() == 'pushup' ? 'Push-ups' : 'Pull-ups';
    final territory = (area != null && area.isNotEmpty) ? ' in $area' : '';

    return '🔥 1-ON-1 FITNESS CHALLENGE!\n\n'
        '$challengerName just crushed $reps $exerciseLabel$territory on E-Ranker!\n'
        'Think you can beat that score? Use referral code "$cleanCode".\n\n'
        '📲 Download on Google Play:\n$playStoreUrl';
  }

  /// Builds a WhatsApp direct-share deep link.
  static String buildWhatsAppUrl(String text) {
    return 'https://api.whatsapp.com/send?text=${Uri.encodeComponent(text)}';
  }
}
