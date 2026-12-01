/// Every Firestore path in one place.
class FirestorePaths {
  const FirestorePaths._();

  static const users = 'users';
  static const artifacts = 'artifacts';
  static const collections = 'collections';
  static const invitations = 'invitations';

  static String favorites(String uid) => '$users/$uid/favorites';
  static String consents(String uid) => '$users/$uid/consents';
  static String texts(String aid) => '$artifacts/$aid/texts';
  static String assets(String aid) => '$artifacts/$aid/assets';
  static String comments(String aid) => '$artifacts/$aid/comments';
  static String likes(String aid) => '$artifacts/$aid/likes';
  static String items(String cid) => '$collections/$cid/items';
}
