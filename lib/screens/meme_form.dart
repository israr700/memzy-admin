import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../data/cloud.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/ui.dart';

const _videoExt = ['mp4', 'mov', 'mkv', 'webm', '3gp', 'avi', 'm4v'];
const _quickEmoji = ['😂', '🤣', '😱', '😍', '🥲', '😤', '🤯', '😎', '🙄', '💔', '🎂', '🏏', '💍', '🌙', '📚', '💼'];

class _Item {
  final XFile file;
  final bool video;
  final int bytes;
  final TextEditingController title;
  String emoji = '😂';
  double progress = 0;
  String state = 'waiting'; // waiting / uploading / done / error
  String error = '';
  _Item(this.file, this.video, this.bytes, String t) : title = TextEditingController(text: t);
}

/// Add one or many memes (new), or edit one (edit != null)
class MemeForm extends StatefulWidget {
  final Meme? edit;
  const MemeForm({super.key, this.edit});
  @override
  State<MemeForm> createState() => _MemeFormState();
}

class _MemeFormState extends State<MemeForm> {
  final _items = <_Item>[];
  late final _title = TextEditingController(text: widget.edit?.title ?? '');
  late String _emoji = widget.edit?.emoji ?? '😂';
  late String _cat = widget.edit?.cat ?? '';
  late String _lang = widget.edit?.lang ?? 'ur';
  late bool _enabled = widget.edit?.enabled ?? true;
  late bool _featured = widget.edit?.featured ?? false;
  late bool _sound = widget.edit?.sound ?? false;
  bool _busy = false;

  bool get _isEdit => widget.edit != null;

  Future<void> _pick() async {
    try {
      final files = await ImagePicker().pickMultipleMedia();
      for (final f in files) {
        final ext = f.name.split('.').last.toLowerCase();
        final bytes = await f.length();
        final name = f.name.contains('.') ? f.name.substring(0, f.name.lastIndexOf('.')) : f.name;
        final title = name.replaceAll(RegExp(r'[_\-]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
        _items.add(_Item(f, _videoExt.contains(ext), bytes, title));
      }
      setState(() {});
    } catch (e) {
      if (mounted) snack(context, 'Could not open gallery: $e', error: true);
    }
  }

  Future<void> _uploadAll() async {
    if (_cat.isEmpty) return snack(context, 'Choose a category first', error: true);
    if (_items.isEmpty) return snack(context, 'Pick at least one video or image', error: true);
    setState(() => _busy = true);
    var ok = 0;
    for (final it in _items) {
      if (it.state == 'done') continue;
      if (it.title.text.trim().isEmpty) {
        setState(() => it..state = 'error'..error = 'Title is empty');
        continue;
      }
      if (it.video && it.bytes > Cloud.maxVideoMb * 1024 * 1024) {
        setState(() => it..state = 'error'..error = 'Video is over ${Cloud.maxVideoMb} MB (free plan limit)');
        continue;
      }
      setState(() => it..state = 'uploading'..progress = 0);
      try {
        final up = await Cloud.upload(File(it.file.path), video: it.video, onProgress: (p) {
          if (mounted) setState(() => it.progress = p);
        });
        await memesRef.add({
          'title': it.title.text.trim(),
          'emoji': it.emoji,
          'cat': _cat,
          'lang': _lang,
          'type': up.type,
          'url': up.url,
          'publicId': up.publicId,
          'thumb': up.thumb,
          'sec': up.sec,
          'w': up.width,
          'h': up.height,
          'enabled': _enabled,
          'featured': _featured,
          'sound': _sound,
          'likes': 0,
          'views': 0,
          'shares': 0,
          'createdAt': FieldValue.serverTimestamp(),
        });
        ok++;
        setState(() => it..state = 'done'..progress = 1);
      } catch (e) {
        setState(() => it..state = 'error'..error = errText(e));
      }
    }
    if (!mounted) return;
    setState(() => _busy = false);
    final failed = _items.where((i) => i.state == 'error').length;
    if (failed == 0) {
      snack(context, '$ok meme${ok == 1 ? '' : 's'} uploaded 🎉');
      Navigator.pop(context);
    } else {
      snack(context, '$ok uploaded, $failed failed – check the red ones and try again', error: true);
    }
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) return snack(context, 'Title is empty', error: true);
    setState(() => _busy = true);
    try {
      await memesRef.doc(widget.edit!.id).update({
        'title': _title.text.trim(),
        'emoji': _emoji,
        'cat': _cat,
        'lang': _lang,
        'enabled': _enabled,
        'featured': _featured,
        'sound': _sound,
      });
      if (mounted) {
        snack(context, 'Saved');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) snack(context, errText(e), error: true);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _delete() async {
    final ok = await confirm(context, 'Delete this meme?',
        'It will be removed from the app for everyone. (The file stays in your Cloudinary Media Library – you can delete it there too.)');
    if (!ok) return;
    try {
      await memesRef.doc(widget.edit!.id).delete();
      if (mounted) {
        snack(context, 'Deleted');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) snack(context, errText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.edit;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit meme' : 'Upload memes'),
        actions: [
          if (_isEdit) IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline_rounded, color: C.red)),
        ],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 120), children: [
        if (_isEdit) ...[
          Center(child: MemeThumb(m!.thumb, w: 180, h: 240, r: 24, emoji: m!.emoji)),
          const SizedBox(height: 10),
          Center(
            child: Text('♥ ${compact(m!.likes)}   👁 ${compact(m!.views)}   ↗ ${compact(m!.shares)}   ${m!.type == 'video' ? '⏱ ${m!.sec}s' : m!.type}',
                style: const TextStyle(color: C.sub)),
          ),
          const Label('Title'),
          TextField(controller: _title, maxLines: 2, minLines: 1, decoration: const InputDecoration(hintText: 'Funny title users will see')),
          const Label('Emoji'),
          _emojiRow(_emoji, (e) => setState(() => _emoji = e)),
        ] else ...[
          Box(
            onTap: _busy ? null : _pick,
            color: C.lime.withValues(alpha: .1),
            padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
            child: const Column(children: [
              Icon(Icons.video_library_rounded, color: C.lime, size: 40),
              SizedBox(height: 8),
              Text('Pick videos / images', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              SizedBox(height: 4),
              Text('You can select many at once. Videos up to 100 MB.', textAlign: TextAlign.center, style: TextStyle(color: C.sub, fontSize: 12)),
            ]),
          ),
          for (final it in _items) ...[const SizedBox(height: 10), _itemCard(it)],
        ],
        const Label('Category'),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: catsRef.orderBy('order').snapshots(),
          builder: (_, s) {
            final cats = (s.data?.docs ?? []).map((d) => Cat(d.id, d.data())).toList();
            if (s.hasData && cats.isEmpty) {
              return const Box(child: Text('No categories yet. Open the Categories tab and tap "Add starter categories".', style: TextStyle(color: C.sub)));
            }
            return Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in cats)
                ChoiceChip(
                  label: Text('${c.emoji} ${c.en}'),
                  selected: _cat == c.id,
                  onSelected: (_) => setState(() => _cat = c.id),
                  showCheckmark: false,
                  selectedColor: Color(c.color),
                  backgroundColor: C.card,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  labelStyle: TextStyle(color: _cat == c.id ? C.night : C.ink, fontWeight: FontWeight.w700),
                ),
            ]);
          },
        ),
        const Label('Language'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final l in kLangs.entries)
            ChoiceChip(
              label: Text(l.value),
              selected: _lang == l.key,
              onSelected: (_) => setState(() => _lang = l.key),
              showCheckmark: false,
              selectedColor: C.lime,
              backgroundColor: C.card,
              side: BorderSide.none,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              labelStyle: TextStyle(color: _lang == l.key ? C.night : C.ink, fontWeight: FontWeight.w700),
            ),
        ]),
        const SizedBox(height: 14),
        Box(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _enabled,
              onChanged: (v) => setState(() => _enabled = v),
              title: const Text('Show to users', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Off = saved but hidden', style: TextStyle(color: C.sub, fontSize: 12)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _featured,
              onChanged: (v) => setState(() => _featured = v),
              title: const Text('Featured', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Shown in the big Trending slider', style: TextStyle(color: C.sub, fontSize: 12)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _sound,
              onChanged: (v) => setState(() => _sound = v),
              title: const Text('🔊 Sound sticker', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Short clip (best under 10 sec) – shows in the Stickers tab, not in Reels',
                  style: TextStyle(color: C.sub, fontSize: 12)),
            ),
          ]),
        ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: _isEdit
              ? BigButton('Save changes', icon: Icons.check_rounded, busy: _busy, onTap: _save)
              : BigButton(_items.isEmpty ? 'Upload' : 'Upload ${_items.where((i) => i.state != 'done').length}',
                  icon: Icons.cloud_upload_rounded, busy: _busy, onTap: _uploadAll),
        ),
      ),
    );
  }

  Widget _emojiRow(String value, ValueChanged<String> onPick) {
    return SizedBox(
      height: 44,
      child: ListView(scrollDirection: Axis.horizontal, children: [
        for (final e in _quickEmoji)
          GestureDetector(
            onTap: () => onPick(e),
            child: Container(
              width: 44,
              margin: const EdgeInsets.only(right: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: value == e ? C.lime.withValues(alpha: .25) : C.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: value == e ? C.lime : Colors.transparent),
              ),
              child: Text(e, style: const TextStyle(fontSize: 22)),
            ),
          ),
      ]),
    );
  }

  Widget _itemCard(_Item it) {
    final color = switch (it.state) { 'done' => C.lime, 'error' => C.red, 'uploading' => C.blue, _ => C.sub };
    final mb = (it.bytes / 1024 / 1024).toStringAsFixed(1);
    return Box(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 52,
              height: 52,
              child: it.video
                  ? Container(color: C.card2, child: const Icon(Icons.movie_rounded, color: C.lime))
                  : Image.file(File(it.file.path), fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(it.file.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.sub, fontSize: 12)),
              const SizedBox(height: 2),
              Text('${it.video ? 'Video' : 'Image'} · $mb MB', style: const TextStyle(color: C.muted, fontSize: 12)),
            ]),
          ),
          if (it.state == 'done')
            const Icon(Icons.check_circle_rounded, color: C.lime)
          else if (!_busy)
            IconButton(onPressed: () => setState(() => _items.remove(it)), icon: const Icon(Icons.close_rounded, color: C.sub)),
        ]),
        const SizedBox(height: 10),
        TextField(
          controller: it.title,
          enabled: it.state != 'done' && !_busy,
          decoration: const InputDecoration(hintText: 'Title', isDense: true),
        ),
        const SizedBox(height: 8),
        _emojiRow(it.emoji, (e) => setState(() => it.emoji = e)),
        if (it.state == 'uploading' || it.state == 'done') ...[
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(value: it.progress, minHeight: 6, color: color, backgroundColor: C.card2),
          ),
        ],
        if (it.state == 'error') ...[
          const SizedBox(height: 8),
          Text(it.error, style: const TextStyle(color: C.red, fontSize: 12)),
        ],
      ]),
    );
  }
}
