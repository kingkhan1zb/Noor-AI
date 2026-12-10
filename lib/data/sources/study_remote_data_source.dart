/// Swap-able persistence boundary for study data.
///
/// Implementations: Firestore (production) and in-memory seeded demo storage.
abstract interface class StudyRemoteDataSource {
  Future<Map<String, List<Map<String, dynamic>>>> loadAll(String uid);

  Future<void> upsert({
    required String collection,
    required String docId,
    required Map<String, dynamic> data,
  });

  Future<void> remove({
    required String collection,
    required String docId,
  });
}
