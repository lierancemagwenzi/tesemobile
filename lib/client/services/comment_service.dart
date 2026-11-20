import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:smacredit/src/repositories/firestore_env.dart';
import 'package:smacredit/src/repositories/user_repository.dart';

class CommentService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> _ensureFirebaseAuth() async {
    if (FirebaseAuth.instance.currentUser != null) return;
    final fbToken = currentuser.value.user?.fireBaseToken;
    if (fbToken != null && fbToken.isNotEmpty) {
      try {
        await FirebaseAuth.instance.signInWithCustomToken(fbToken);
      } catch (e) {
        print('CommentService: Firebase sign-in failed: $e');
      }
    }
  }

  Future<void> postComment(
    int videoId,
    int userId,
    String username,
    String text, {
    String? parentCommentId,
  }) async {
    try {
      await _ensureFirebaseAuth();

      await _db
          .collection(videosCollectionName)
          .doc(videoId.toString())
          .collection('comments')
          .add({
            'user_id': userId.toString(),
            'user_name': username,
            'comment': text,
            'time': FieldValue.serverTimestamp(),
            'parent_id': parentCommentId,
          });
    } catch (e) {
      print('CommentService.postComment error: $e');
    }
  }

  // Shared by the video player, audio/music player, and shorts screen — all three store
  // comments under videos/{videoId}/comments. Callers must verify ownership (user_id) before
  // calling this; kept as a plain delete here to match postComment's style.
  Future<void> deleteComment(int videoId, String commentId) async {
    try {
      await _ensureFirebaseAuth();
      await _db
          .collection(videosCollectionName)
          .doc(videoId.toString())
          .collection('comments')
          .doc(commentId)
          .delete();
    } catch (e) {
      print('CommentService.deleteComment error: $e');
    }
  }

  // Live comments live under a separate live-events/{eventId}/comments path.
  Future<void> deleteLiveComment(String eventId, String commentId) async {
    try {
      await _ensureFirebaseAuth();
      await _db
          .collection(liveEventsCollectionName)
          .doc(eventId)
          .collection('comments')
          .doc(commentId)
          .delete();
    } catch (e) {
      print('CommentService.deleteLiveComment error: $e');
    }
  }
}
