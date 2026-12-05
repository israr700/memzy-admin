import 'package:cloud_firestore/cloud_firestore.dart';
import '../config.dart';

final db = FirebaseFirestore.instance;
final memesRef = db.collection('memes');
final catsRef = db.collection('categories');
final packsRef = db.collection('packs');
final reportsRef = db.collection('reports');
final configRef = db.collection('config').doc('app');
final usersRef = db.collection('users');
final chatsRef = db.collection('chats');
final notifsRef = db.collection('notifications');

const kLangs = {
  'en': 'English',
  'hi': 'Hindi',
  'ur': 'Urdu',
  'ar': 'Arabic',
  'es': 'Spanish',
  'pt': 'Portuguese',
  'id': 'Indonesian',
  'bn': 'Bengali',
  'tr': 'Turkish',
  'fr': 'French',
};

int _i(dynamic v) => v is num ? v.toInt() : 0;

class Cat {
  final String id, en, ur, hi, emoji, asset, imageUrl;
  final int color, order;
  final bool enabled;
  Cat(this.id, Map<String, dynamic> d)
      : en = d['en'] ?? id,
        ur = d['ur'] ?? '',
        hi = d['hi'] ?? '',
        emoji = d['emoji'] ?? '😂',
        asset = d['asset'] ?? '',
        imageUrl = d['imageUrl'] ?? '',
        color = _i(d['color']) == 0 ? 0xFFC8F560 : _i(d['color']),
        order = _i(d['order']),
        enabled = d['enabled'] != false;
}

class Meme {
  final String id, title, cat, lang, type, url, publicId, thumb, emoji;
  final int likes, views, shares, sec;
  final bool enabled, featured, sound;
  final DateTime? created;
  Meme(this.id, Map<String, dynamic> d)
      : title = d['title'] ?? '',
        cat = d['cat'] ?? '',
        lang = d['lang'] ?? 'ur',
        type = d['type'] ?? 'video',
        url = d['url'] ?? '',
        publicId = d['publicId'] ?? '',
        thumb = d['thumb'] ?? '',
        emoji = d['emoji'] ?? '😂',
        likes = _i(d['likes']),
        views = _i(d['views']),
        shares = _i(d['shares']),
        sec = _i(d['sec']),
        enabled = d['enabled'] == true,
        featured = d['featured'] == true,
        sound = d['sound'] == true,
        created = (d['createdAt'] as Timestamp?)?.toDate();
}

class AppUser {
  final String id, name, phone;
  final bool blocked;
  final DateTime? created, lastSeen;
  AppUser(this.id, Map<String, dynamic> d)
      : name = (d['name'] ?? '') as String,
        phone = (d['phone'] ?? '') as String,
        blocked = d['blocked'] == true,
        created = (d['createdAt'] as Timestamp?)?.toDate(),
        lastSeen = (d['lastSeen'] as Timestamp?)?.toDate();
}

/// Send a notification to every user, or to one user (uid)
Future<void> sendNotification(String title, String body, {String? uid}) async {
  final data = {'title': title, 'body': body, 'time': FieldValue.serverTimestamp()};
  if (uid == null) {
    await notifsRef.add(data);
  } else {
    await usersRef.doc(uid).collection('inbox').add(data);
  }
}

class StickerItem {
  final String publicId, url, emoji;
  StickerItem(this.publicId, this.url, this.emoji);
  StickerItem.from(Map<String, dynamic> d)
      : publicId = d['publicId'] ?? '',
        url = d['url'] ?? '',
        emoji = d['emoji'] ?? '😂';
  Map<String, dynamic> toMap() => {'publicId': publicId, 'url': url, 'emoji': emoji};
  /// 512x512 webp – the format WhatsApp needs
  String get preview => publicId.isEmpty ? url : 'https://res.cloudinary.com/$kCloudName/image/upload/c_pad,w_256,h_256,b_transparent,f_webp,q_80/$publicId';
}

class Pack {
  final String id, name, author;
  final int color, order, downloads;
  final bool enabled, animated;
  final List<StickerItem> stickers;
  Pack(this.id, Map<String, dynamic> d)
      : name = d['name'] ?? '',
        author = d['author'] ?? 'Memzy',
        color = _i(d['color']) == 0 ? 0xFFC8F560 : _i(d['color']),
        order = _i(d['order']),
        downloads = _i(d['downloads']),
        enabled = d['enabled'] == true,
        animated = d['animated'] == true,
        stickers = ((d['stickers'] as List?) ?? []).map((e) => StickerItem.from(Map<String, dynamic>.from(e as Map))).toList();
}

/// The 10 starter categories – same ids as the user app, so its 3D images match.
final kDefaultCats = <Map<String, dynamic>>[
  {'id': 'funny', 'en': 'Funny', 'ur': 'مزاحیہ', 'hi': 'फ़नी', 'emoji': '😂', 'color': 0xFFFFC83D},
  {'id': 'dosti', 'en': 'Dosti', 'ur': 'دوستی', 'hi': 'दोस्ती', 'emoji': '🤝', 'color': 0xFFC8F560},
  {'id': 'love', 'en': 'Love', 'ur': 'محبت', 'hi': 'प्यार', 'emoji': '❤️', 'color': 0xFFFF3D6E},
  {'id': 'reactions', 'en': 'Reactions', 'ur': 'ری ایکشن', 'hi': 'रिएक्शन', 'emoji': '😮', 'color': 0xFFFFB020},
  {'id': 'birthday', 'en': 'Birthday', 'ur': 'سالگرہ', 'hi': 'बर्थडे', 'emoji': '🎂', 'color': 0xFFFF7A1A},
  {'id': 'eid', 'en': 'Eid', 'ur': 'عید', 'hi': 'ईद', 'emoji': '🌙', 'color': 0xFFFFD84D},
  {'id': 'cricket', 'en': 'Cricket', 'ur': 'کرکٹ', 'hi': 'क्रिकेट', 'emoji': '🏏', 'color': 0xFF2ED47A},
  {'id': 'office', 'en': 'Office', 'ur': 'آفس', 'hi': 'ऑफ़िस', 'emoji': '💼', 'color': 0xFFFF8C42},
  {'id': 'school', 'en': 'School', 'ur': 'سکول', 'hi': 'स्कूल', 'emoji': '📚', 'color': 0xFF4FC3F7},
  {'id': 'shaadi', 'en': 'Shaadi', 'ur': 'شادی', 'hi': 'शादी', 'emoji': '💍', 'color': 0xFFFFB347},
];

Future<void> seedCategories() async {
  final b = db.batch();
  for (var i = 0; i < kDefaultCats.length; i++) {
    final c = Map<String, dynamic>.from(kDefaultCats[i]);
    final id = c.remove('id') as String;
    b.set(catsRef.doc(id), {...c, 'asset': 'cat_$id', 'imageUrl': '', 'order': i, 'enabled': true}, SetOptions(merge: true));
  }
  await b.commit();
}

/// Short, friendly error text (permission errors usually mean the rules email is wrong).
String errText(Object e) {
  final s = e.toString();
  if (s.contains('permission-denied')) return 'Permission denied – check that your admin email is in the Firestore rules and they are published.';
  if (s.contains('network') || s.contains('unavailable')) return 'No internet connection.';
  if (s.contains('invalid-credential') || s.contains('wrong-password') || s.contains('user-not-found')) return 'Wrong email or password.';
  if (s.contains('too-many-requests')) return 'Too many tries. Wait a few minutes.';
  return s.replaceAll(RegExp(r'^\[[^\]]+\]\s*'), '');
}
