import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config.dart';

class Uploaded {
  final String url, publicId, type, thumb;
  final int sec, width, height;
  Uploaded(this.url, this.publicId, this.type, this.thumb, this.sec, this.width, this.height);
}

/// Uploads one file to Cloudinary (unsigned preset) and reports progress 0..1.
class Cloud {
  static const maxVideoMb = 100;

  static String videoThumb(String publicId) =>
      'https://res.cloudinary.com/$kCloudName/video/upload/so_1,w_480,c_limit,q_auto/$publicId.jpg';

  static Future<Uploaded> upload(File file, {required bool video, String folder = 'memzy/memes', void Function(double)? onProgress}) async {
    final kind = video ? 'video' : 'image';
    final uri = Uri.parse('https://api.cloudinary.com/v1_1/$kCloudName/$kind/upload');
    final req = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = kUploadPreset
      ..fields['folder'] = folder
      ..files.add(await http.MultipartFile.fromPath('file', file.path));
    final total = req.contentLength;
    final body = req.finalize();
    final out = http.StreamedRequest('POST', uri)
      ..headers.addAll(req.headers)
      ..contentLength = total;
    var sent = 0;
    body.listen((chunk) {
      sent += chunk.length;
      onProgress?.call(total == 0 ? 0 : sent / total);
      out.sink.add(chunk);
    }, onDone: () => out.sink.close(), onError: (Object e) => out.sink.addError(e), cancelOnError: true);
    final res = await http.Response.fromStream(await out.send().timeout(const Duration(minutes: 10)));
    final d = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      final msg = (d['error'] is Map) ? d['error']['message'] : res.body;
      throw Exception('Upload failed: $msg');
    }
    final pid = d['public_id'] as String;
    return Uploaded(
      d['secure_url'] as String,
      pid,
      video ? 'video' : (d['format'] == 'gif' ? 'gif' : 'image'),
      video ? videoThumb(pid) : (d['secure_url'] as String),
      ((d['duration'] as num?) ?? 0).round(),
      ((d['width'] as num?) ?? 0).toInt(),
      ((d['height'] as num?) ?? 0).toInt(),
    );
  }
}
