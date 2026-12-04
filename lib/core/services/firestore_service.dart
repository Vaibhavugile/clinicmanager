
import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  FirestoreService._();

  static final FirestoreService instance = FirestoreService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  FirebaseFirestore get database => _db;

  // Get a collection reference.
  CollectionReference<Map<String, dynamic>> collection(
    String path,
  ) {
    _validatePath(path);
    return _db.collection(path);
  }

  // Get a document reference.
  DocumentReference<Map<String, dynamic>> document(
    String path,
  ) {
    _validatePath(path);
    return _db.doc(path);
  }

  // Create a document with an automatically generated ID.
  Future<String> create({
    required String collectionPath,
    required Map<String, dynamic> data,
  }) async {
    final now = FieldValue.serverTimestamp();

    final documentData = {
      ...data,
      'createdAt': now,
      'updatedAt': now,
      'isDeleted': false,
    };

    final reference = collection(collectionPath).doc();

    await reference.set(documentData);

    return reference.id;
  }

  // Create or overwrite a document using a specified ID.
  Future<void> set({
    required String documentPath,
    required Map<String, dynamic> data,
    bool merge = false,
  }) async {
    await document(documentPath).set(
      {
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: merge),
    );
  }

  // Fetch a single document.
  Future<Map<String, dynamic>?> get({
    required String documentPath,
  }) async {
    final snapshot = await document(documentPath).get();

    if (!snapshot.exists) return null;

    return {
      'id': snapshot.id,
      ...?snapshot.data(),
    };
  }

  // Fetch documents from a collection.
  Future<List<Map<String, dynamic>>> getAll({
    required String collectionPath,
    bool includeDeleted = false,
  }) async {
    Query<Map<String, dynamic>> query =
        collection(collectionPath);

    if (!includeDeleted) {
      query = query.where('isDeleted', isEqualTo: false);
    }

    final snapshot = await query.get();

    return snapshot.docs.map((doc) {
      return {
        'id': doc.id,
        ...doc.data(),
      };
    }).toList();
  }

  // Update an existing document.
  Future<void> update({
    required String documentPath,
    required Map<String, dynamic> data,
  }) async {
    await document(documentPath).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Soft-delete a document instead of permanently deleting it.
  Future<void> softDelete({
    required String documentPath,
    required String deletedBy,
  }) async {
    await document(documentPath).update({
      'isDeleted': true,
      'deletedAt': FieldValue.serverTimestamp(),
      'deletedBy': deletedBy,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Listen to a single document.
  Stream<Map<String, dynamic>?> watchDocument({
    required String documentPath,
  }) {
    return document(documentPath).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;

      return {
        'id': snapshot.id,
        ...?snapshot.data(),
      };
    });
  }

  // Listen to a collection.
  Stream<List<Map<String, dynamic>>> watchCollection({
    required String collectionPath,
    bool includeDeleted = false,
  }) {
    Query<Map<String, dynamic>> query =
        collection(collectionPath);

    if (!includeDeleted) {
      query = query.where('isDeleted', isEqualTo: false);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return {
          'id': doc.id,
          ...doc.data(),
        };
      }).toList();
    });
  }

  // Run a transaction.
  Future<T> runTransaction<T>(
    Future<T> Function(Transaction transaction) action,
  ) {
    return _db.runTransaction(action);
  }

  // Run multiple writes in one batch.
  Future<void> commitBatch(
    void Function(WriteBatch batch) action,
  ) async {
    final batch = _db.batch();

    action(batch);

    await batch.commit();
  }

  // Validate Firestore paths.
  void _validatePath(String path) {
    if (path.trim().isEmpty) {
      throw ArgumentError('Firestore path cannot be empty.');
    }
  }
}
