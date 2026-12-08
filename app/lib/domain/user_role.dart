/// Skill level chosen at sign-up. Decides which tab bar and start tab
/// the user gets (plan §2.1).
enum UserRole {
  beginner('Beginner'),
  club('Club'),
  coach('Coach');

  const UserRole(this.label);

  final String label;
}
