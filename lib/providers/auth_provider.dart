import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? _user;
  AuthStatus _status = AuthStatus.initial;
  String? _errorMessage;
  String _displayName = '';
  String _email = '';

  User? get user => _user;
  AuthStatus get status => _status;
  String? get errorMessage => _errorMessage;
  String get displayName => _displayName;
  String get email => _email;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  AuthProvider() {
    _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  void _onAuthStateChanged(User? user) {
    _user = user;
    if (user != null) {
      _status = AuthStatus.authenticated;
      _email = user.email ?? '';
      _loadUserProfile(user.uid);
    } else {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<void> _loadUserProfile(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        final data = doc.data()!;
        _displayName = data['displayName'] ?? _auth.currentUser?.email?.split('@')[0] ?? 'User';
      } else {
        _displayName = _auth.currentUser?.email?.split('@')[0] ?? 'User';
      }
      notifyListeners();
    } catch (_) {
      _displayName = _auth.currentUser?.email?.split('@')[0] ?? 'User';
      notifyListeners();
    }
  }

  Future<bool> signIn(String email, String password) async {
    _setLoading();
    try {
      await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(_friendlyError(e.code));
      return false;
    }
  }

  Future<bool> signUp(String name, String email, String password) async {
    _setLoading();
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await cred.user!.updateDisplayName(name);
      await _db.collection('users').doc(cred.user!.uid).set({
        'displayName': name,
        'email': email.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      _displayName = name;
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(_friendlyError(e.code));
      return false;
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  void _setLoading() {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();
  }

  void _setError(String msg) {
    _status = AuthStatus.unauthenticated;
    _errorMessage = msg;
    notifyListeners();
  }

  String _friendlyError(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password should be at least 6 characters.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'invalid-credential':
        return 'Invalid email or password.';
      default:
        return 'An error occurred. Please try again.';
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}