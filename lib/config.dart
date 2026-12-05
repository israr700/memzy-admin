import 'package:firebase_core/firebase_core.dart';

/// Firebase project "memzy-5b3b3" – admin app (com.israr.memzy.admin).
/// These keys are not secret: the Firestore rules decide who can write.
const kFirebase = FirebaseOptions(
  apiKey: 'AIzaSyDPcJ_s3eI3Tkv8OhhlnjsSzInn9KI-IL4',
  appId: '1:650546011860:android:0adb3d60f3575dd569a541',
  messagingSenderId: '650546011860',
  projectId: 'memzy-5b3b3',
  storageBucket: 'memzy-5b3b3.firebasestorage.app',
);

/// Cloudinary (free) – videos, images and stickers live here.
const kCloudName = 'deao9zkq3';
const kUploadPreset = 'memzy_upload';
