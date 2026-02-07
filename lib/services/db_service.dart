/// Stub DbService used while Firebase is disabled. Implement Firestore
/// persistence when enabling Firebase in the project.
class DbService {
  Future<void> saveUserProfile(String uid, Map<String, dynamic> data) async {
    // No-op
  }

  Future<void> saveMessage(String uid, Map<String, dynamic> message) async {
    // No-op
  }

  // Placeholder stream: returns an empty stream
  Stream<List<Map<String, dynamic>>> messagesStream(String uid) async* {
    yield [];
  }
}
