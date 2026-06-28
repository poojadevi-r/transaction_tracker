import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    // On Web, the clientId is required if not specified in index.html meta tag. 
    // If you have your real Web Client ID, paste it below. 
    // Otherwise, removing the mock one is the first step to fixing the 401 error.
    clientId: kIsWeb ? '423283651261-3hm5vbegh1qvt24plduado7k0n7gqm38.apps.googleusercontent.com' : null,
    serverClientId: '423283651261-3hm5vbegh1qvt24plduado7k0n7gqm38.apps.googleusercontent.com',
  );

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Sign in with Google
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // Trigger the authentication flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        // The user canceled the sign-in
        return null;
      }

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Create a new credential
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Once signed in, return the UserCredential
      return await _auth.signInWithCredential(credential);
    } catch (e) {
      debugPrint("Error signing in with Google: $e");
      return null;
    }
  }

  // Sign out
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  // Check if user is on the whitelist
  Future<bool> isUserAuthorized(String email) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('authorized_users').doc(email).get();
      return doc.exists;
    } catch (e) {
      return false;
    }
  }
}
