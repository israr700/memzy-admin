import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../data/cloud.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/ui.dart';

class PacksTab extends StatelessWidget {
  const PacksTab({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sticker packs')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.lime,
        foregroundColor: C.night,
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PackForm())),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New pack', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: packsRef.orderBy('order').snapshots(),
        builder: (_, s) {
          if (s.hasError) return EmptyBox(title: 'Could not load', body: errText(s.error!), image: 'assets/mascot_phone.webp');
          if (!s.hasData) return const Center(child: CircularProgressIndicator(color: C.lime));
          final list = s.data!.docs.map((d) => Pack(d.id, d.data())).toList();
          if (list.isEmpty) {
            return const EmptyBox(
              title: 'No sticker packs yet',
              body: 'Make a pack with 3 to 30 transparent PNG/WebP images. Users add it to WhatsApp in one tap.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final p = list[i];
              return Box(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PackForm(edit: p))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: Color(p.color), shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                    Text('${p.stickers.length}', style: const TextStyle(color: C.sub, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 4),
                    Switch(
                      value: p.enabled,
                      onChanged: (v) {
                        if (v && p.stickers.length < 3) {
                          snack(context, 'WhatsApp needs at least 3 stickers in a pack', error: true);
                          return;
                        }
                        packsRef.doc(p.id).update({'enabled': v}).catchError((Object e) {
                          if (context.mounted) snack(context, errText(e), error: true);
                        });
                      },
                    ),
                  ]),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 56,
                    child: ListView(scrollDirection: Axis.horizontal, children: [
                      for (final st in p.stickers.take(8))
                        Padding(padding: const EdgeInsets.only(right: 8), child: Image.network(st.preview, width: 56, height: 56)),
                    ]),
                  ),
                  const SizedBox(height: 6),
                  Text('${compact(p.downloads)} added to WhatsApp', style: const TextStyle(color: C.muted, fontSize: 12)),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}

class PackForm extends StatefulWidget {
  final Pack? edit;
  const PackForm({super.key, this.edit});
  @override
  State<PackForm> createState() => _PackFormState();
}

class _PackFormState extends State<PackForm> {
  late final _name = TextEditingController(text: widget.edit?.name ?? '');
  late int _color = widget.edit?.color ?? kSwatches.first;
  late bool _enabled = widget.edit?.enabled ?? true;
  late final List<StickerItem> _stickers = [...?widget.edit?.stickers];
  bool _busy = false;
  String _status = '';

  Future<void> _add() async {
    final files = await ImagePicker().pickMultiImage();
    if (files.isEmpty) return;
    if (_stickers.length + files.length > 30) {
      if (mounted) snack(context, 'A pack can have max 30 stickers', error: true);
      return;
    }
    setState(() => _busy = true);
    for (var i = 0; i < files.length; i++) {
      setState(() => _status = 'Uploading ${i + 1} of ${files.length}…');
      try {
        final u = await Cloud.upload(File(files[i].path), video: false, folder: 'memzy/stickers');
        setState(() => _stickers.add(StickerItem(u.publicId, u.url, '😂')));
      } catch (e) {
        if (mounted) snack(context, errText(e), error: true);
      }
    }
    if (mounted) setState(() {
      _busy = false;
      _status = '';
    });
  }

  Future<void> _emoji(int i) async {
    final c = TextEditingController(text: _stickers[i].emoji);
    final r = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: C.card,
        title: const Text('Sticker emoji'),
        content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: '😂')),
        actions: [FilledButton(onPressed: () => Navigator.pop(context, c.text.trim()), child: const Text('OK'))],
      ),
    );
    if (r != null && r.isNotEmpty) {
      setState(() => _stickers[i] = StickerItem(_stickers[i].publicId, _stickers[i].url, r));
    }
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return snack(context, 'Pack name is required', error: true);
    if (_stickers.length < 3) return snack(context, 'Add at least 3 stickers (WhatsApp rule)', error: true);
    setState(() => _busy = true);
    final data = {
      'name': _name.text.trim(),
      'author': 'Memzy',
      'color': _color,
      'enabled': _enabled,
      'animated': false,
      'stickers': _stickers.map((s) => s.toMap()).toList(),
      'tray': _stickers.first.publicId,
    };
    try {
      if (widget.edit != null) {
        await packsRef.doc(widget.edit!.id).update(data);
      } else {
        final n = (await packsRef.count().get()).count ?? 0;
        await packsRef.add({...data, 'order': n, 'downloads': 0, 'createdAt': FieldValue.serverTimestamp()});
      }
      if (mounted) {
        snack(context, 'Pack saved');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) snack(context, errText(e), error: true);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _delete() async {
    if (!await confirm(context, 'Delete this pack?', 'Users will not see it anymore.')) return;
    try {
      await packsRef.doc(widget.edit!.id).delete();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) snack(context, errText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.edit == null ? 'New sticker pack' : 'Edit pack'),
        actions: [if (widget.edit != null) IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline_rounded, color: C.red))],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 120), children: [
        TextField(controller: _name, decoration: const InputDecoration(labelText: 'Pack name')),
        const Label('Colour'),
        SwatchPicker(value: _color, onChanged: (c) => setState(() => _color = c)),
        const SizedBox(height: 10),
        Box(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _enabled,
            onChanged: (v) => setState(() => _enabled = v),
            title: const Text('Show to users', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
        Label('Stickers (${_stickers.length}/30)'),
        const Text('Use transparent PNG or WebP, square looks best. Tap a sticker to set its emoji, long-press to remove. The first one is the pack icon.',
            style: TextStyle(color: C.sub, fontSize: 12, height: 1.4)),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: [
            for (var i = 0; i < _stickers.length; i++)
              GestureDetector(
                onTap: () => _emoji(i),
                onLongPress: () => setState(() => _stickers.removeAt(i)),
                child: Container(
                  decoration: BoxDecoration(
                    color: C.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: i == 0 ? C.lime : Colors.transparent, width: 1.5),
                  ),
                  child: Stack(children: [
                    Positioned.fill(child: Padding(padding: const EdgeInsets.all(6), child: Image.network(_stickers[i].preview))),
                    Positioned(right: 4, bottom: 2, child: Text(_stickers[i].emoji, style: const TextStyle(fontSize: 14))),
                  ]),
                ),
              ),
            if (_stickers.length < 30)
              GestureDetector(
                onTap: _busy ? null : _add,
                child: Container(
                  decoration: BoxDecoration(color: C.lime.withValues(alpha: .12), borderRadius: BorderRadius.circular(16)),
                  child: _busy && _status.isNotEmpty
                      ? const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: C.lime)))
                      : const Icon(Icons.add_photo_alternate_rounded, color: C.lime, size: 30),
                ),
              ),
          ],
        ),
        if (_status.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_status, style: const TextStyle(color: C.sub))),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: BigButton('Save pack', icon: Icons.check_rounded, busy: _busy, onTap: _save),
        ),
      ),
    );
  }
}
