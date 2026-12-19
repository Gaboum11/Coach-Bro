import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/config/firebase_options.dart';
import '../../core/utils/date_utils.dart';
import '../../domain/models/nutrition_models.dart';
import '../../domain/repositories/nutrition_repository.dart';

class CloudSyncStatus {
  const CloudSyncStatus({
    required this.firebaseReady,
    this.user,
    this.isSyncing = false,
    this.lastSyncedAt,
    this.syncedMealsCount = 0,
    this.errorMessage,
  });

  final bool firebaseReady;
  final User? user;
  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final int syncedMealsCount;
  final String? errorMessage;

  bool get isSignedIn => user != null;

  CloudSyncStatus copyWith({
    bool? firebaseReady,
    User? user,
    bool clearUser = false,
    bool? isSyncing,
    DateTime? lastSyncedAt,
    int? syncedMealsCount,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CloudSyncStatus(
      firebaseReady: firebaseReady ?? this.firebaseReady,
      user: clearUser ? null : (user ?? this.user),
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      syncedMealsCount: syncedMealsCount ?? this.syncedMealsCount,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Servicio de sincronización bidireccional (Offline-First SQLite <-> Cloud Firestore)
/// usando la base de datos nombrada Enterprise (`gymrat-tracker-db`) y Google Sign-In nativo.
class FirestoreNutritionSyncService {
  const FirestoreNutritionSyncService();

  static bool _googleSignInInitialized = false;

  bool get isFirebaseInitialized => Firebase.apps.isNotEmpty;

  FirebaseAuth? get _auth =>
      isFirebaseInitialized ? FirebaseAuth.instance : null;

  FirebaseFirestore? get _db => isFirebaseInitialized
      ? FirebaseFirestore.instanceFor(
          app: Firebase.app(),
          databaseId: DefaultFirebaseOptions.firestoreDatabaseId,
        )
      : null;

  User? get currentUser => _auth?.currentUser;

  /// Inicia sesión con Google de forma nativa en Android (Credential Manager,
  /// sin abrir Chrome ni depender de sessionStorage).
  Future<User?> signInWithGoogle() async {
    final auth = _auth;
    if (auth == null) return null;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      if (!_googleSignInInitialized) {
        await GoogleSignIn.instance.initialize(
          serverClientId: DefaultFirebaseOptions.googleServerClientId,
        );
        _googleSignInInitialized = true;
      }
      try {
        final account = await GoogleSignIn.instance.authenticate();
        final idToken = account.authentication.idToken;
        if (idToken == null || idToken.isEmpty) {
          throw Exception('No se recibió el token de Google.');
        }
        final credential = GoogleAuthProvider.credential(idToken: idToken);
        final userCred = await auth.signInWithCredential(credential);
        return userCred.user;
      } on GoogleSignInException catch (e) {
        if (e.code == GoogleSignInExceptionCode.canceled) {
          return null;
        }
        rethrow;
      }
    }

    final provider = GoogleAuthProvider()..addScope('email');
    final credential = await auth.signInWithProvider(provider);
    return credential.user;
  }

  Future<void> signOut() async {
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        _googleSignInInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await _auth?.signOut();
  }

  /// Sube las metas nutricionales del usuario a `/users/{uid}`.
  Future<void> pushGoals(NutritionGoals goals) async {
    final user = currentUser;
    final db = _db;
    if (user == null || db == null) return;

    await db.collection('users').doc(user.uid).set({
      'ownerId': user.uid,
      'proteinGoalG': goals.proteinGoalG,
      'caloriesGoal': goals.caloriesGoal,
      'carbsGoalG': goals.carbsGoalG,
      'fatGoalG': goals.fatGoalG,
      'dailyStepsGoal': goals.dailyStepsGoal,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    }, SetOptions(merge: true));
  }

  /// Sube una comida individual a `/users/{uid}/meals/{docId}`.
  Future<void> pushMeal(Meal meal) async {
    final user = currentUser;
    final db = _db;
    if (user == null || db == null) return;

    final docId = _mealDocId(meal);
    await db
        .collection('users')
        .doc(user.uid)
        .collection('meals')
        .doc(docId)
        .set({
          'ownerId': user.uid,
          'localId': meal.id ?? meal.loggedAt.millisecondsSinceEpoch,
          'dateKey': meal.dateKey,
          'mealType': meal.mealType.dbValue,
          'notes': meal.notes,
          'coachFeedback': meal.coachFeedback,
          'loggedAt': Timestamp.fromDate(meal.loggedAt),
          'totalCalories': meal.totalCalories,
          'totalProteinG': meal.totalProteinG,
          'totalCarbsG': meal.totalCarbsG,
          'totalFatG': meal.totalFatG,
          'items': meal.items
              .take(50)
              .map(
                (i) => {
                  'name': i.name,
                  'estimatedQuantity': i.estimatedQuantity,
                  'grams': i.grams,
                  'confidence': i.confidence,
                  'calories': i.calories,
                  'proteinG': i.proteinG,
                  'carbsG': i.carbsG,
                  'fatG': i.fatG,
                },
              )
              .toList(),
          'updatedAt': Timestamp.fromDate(DateTime.now()),
        }, SetOptions(merge: true));
  }

  /// Elimina una comida sincronizada de Firestore si existe.
  Future<void> deleteMealByLocalId(int localId) async {
    final user = currentUser;
    final db = _db;
    if (user == null || db == null) return;

    final snap = await db
        .collection('users')
        .doc(user.uid)
        .collection('meals')
        .where('localId', isEqualTo: localId)
        .get();
    for (final doc in snap.docs) {
      await doc.reference.delete();
    }
  }

  /// Sincronización completa de los últimos 14 días (sube locales + baja remotas faltantes).
  Future<int> syncRecentMeals(NutritionRepository repository) async {
    final user = currentUser;
    final db = _db;
    if (user == null || db == null) return 0;

    // 1. Subir metas actuales
    final goals = await repository.getGoals();
    await pushGoals(goals);

    // 2. Subir comidas locales de los últimos 14 días
    final now = DateTime.now();
    final localSignatureSet = <String>{};
    var pushedCount = 0;

    for (var i = 0; i < 14; i++) {
      final dateKey = AppDateUtils.toDateKey(now.subtract(Duration(days: i)));
      final daySummary = await repository.getDailySummary(dateKey);
      for (final meal in daySummary.meals) {
        localSignatureSet.add(_mealSignature(meal.dateKey, meal.loggedAt));
        await pushMeal(meal);
        pushedCount++;
      }
    }

    // 3. Descargar comidas de Firestore que no existan localmente (para restaurar entre dispositivos)
    final remoteSnap = await db
        .collection('users')
        .doc(user.uid)
        .collection('meals')
        .get();

    var pulledCount = 0;
    for (final doc in remoteSnap.docs) {
      final data = doc.data();
      final dateKey = data['dateKey'] as String?;
      final loggedTs = data['loggedAt'];
      if (dateKey == null || loggedTs is! Timestamp) continue;

      final loggedAt = loggedTs.toDate();
      final sig = _mealSignature(dateKey, loggedAt);
      if (localSignatureSet.contains(sig)) continue;

      final rawItems = (data['items'] as List<dynamic>? ?? const []);
      final items = rawItems.whereType<Map<String, dynamic>>().map((m) {
        return MealItem(
          name: (m['name'] as String?) ?? 'Alimento',
          estimatedQuantity: (m['estimatedQuantity'] as String?) ?? '1 porción',
          grams: (m['grams'] as num?)?.toDouble(),
          confidence: (m['confidence'] as String?) ?? 'confirmada',
          calories: (m['calories'] as num?)?.toInt() ?? 0,
          proteinG: (m['proteinG'] as num?)?.toDouble() ?? 0,
          carbsG: (m['carbsG'] as num?)?.toDouble() ?? 0,
          fatG: (m['fatG'] as num?)?.toDouble() ?? 0,
        );
      }).toList();

      if (items.isEmpty) continue;
      final restoredMeal = Meal(
        dateKey: dateKey,
        mealType: MealTypeX.fromDb((data['mealType'] as String?) ?? 'almuerzo'),
        notes: data['notes'] as String?,
        coachFeedback: data['coachFeedback'] as String?,
        loggedAt: loggedAt,
        items: items,
      );
      await repository.saveMeal(restoredMeal, saveToFrequentFoods: false);
      localSignatureSet.add(sig);
      pulledCount++;
    }

    return pushedCount + pulledCount;
  }

  static String _mealDocId(Meal meal) {
    final ts = meal.loggedAt.millisecondsSinceEpoch;
    return '${meal.dateKey}_$ts';
  }

  static String _mealSignature(String dateKey, DateTime loggedAt) {
    return '${dateKey}_${loggedAt.millisecondsSinceEpoch ~/ 1000}';
  }
}
