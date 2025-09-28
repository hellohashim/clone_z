import 'package:clone_z/utils/utils.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthMethods {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<bool> signInWithGoogle(BuildContext context) async {
    bool res = false;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }

      await GoogleSignIn.instance.initialize();
      final GoogleSignInAccount? googleUser =
          await GoogleSignIn.instance.authenticate();
      if (googleUser == null) {
        showSnackbar(context, 'Google sign-in aborted');
        return false;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      const List<String> scopes = <String>['email', 'openid', 'profile'];
      final GoogleSignInClientAuthorization? authorization =
          await googleUser.authorizationClient.authorizationForScopes(scopes);

      final String? idToken = googleAuth.idToken;
      final String? accessToken = authorization?.accessToken;

      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: accessToken,
      );

      final UserCredential userCredential =
          await _auth.signInWithCredential(credential);

      final User? user = userCredential.user;
      if (user != null) {
        final bool isNew = userCredential.additionalUserInfo?.isNewUser ?? false;
        if (isNew) {
          await _firestore.collection('users').doc(user.uid).set({
            'username': user.displayName,
            'uid': user.uid,
            'profilePhoto': user.photoURL,
          });
        }
        res = true;
      } else {
        res = false;
      }
    } on FirebaseAuthException catch (e) {
      res = false;
      showSnackbar(context, e.message ?? 'Authentication error');
    } catch (e) {
      res = false;
      showSnackbar(context, e.toString());
    }
    return res;
  }

  Future<void> signOut() async {
    await _auth.signOut();
    await GoogleSignIn.instance.signOut();
  }

  User? get currentUser => _auth.currentUser;
}
