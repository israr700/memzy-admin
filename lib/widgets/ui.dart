import 'package:flutter/material.dart';
import '../theme.dart';

void snack(BuildContext context, String text, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        Icon(error ? Icons.error_outline_rounded : Icons.check_circle_rounded, color: error ? C.red : C.lime, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ]),
    ));
}

Future<bool> confirm(BuildContext context, String title, String body, {String yes = 'Delete'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: C.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      content: Text(body, style: const TextStyle(color: C.sub)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel', style: TextStyle(color: C.sub))),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: C.red, foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(context, true),
          child: Text(yes),
        ),
      ],
    ),
  );
  return r == true;
}

class Box extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color color;
  const Box({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.color = C.card});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final bool solid;
  const Pill(this.text, {super.key, this.color = C.lime, this.solid = false});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: solid ? color : color.withValues(alpha: .15), borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: TextStyle(color: solid ? C.night : color, fontSize: 11, fontWeight: FontWeight.w800)),
    );
  }
}

class BigButton extends StatelessWidget {
  final String text;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool busy;
  final Color color;
  const BigButton(this.text, {super.key, this.icon, this.onTap, this.busy = false, this.color = C.lime});
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      width: double.infinity,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: C.night,
          disabledBackgroundColor: color.withValues(alpha: .4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(27)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        onPressed: busy ? null : onTap,
        child: busy
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.6, color: C.night))
            : Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
                Text(text),
              ]),
      ),
    );
  }
}

class EmptyBox extends StatelessWidget {
  final String title, body;
  final String image;
  final Widget? action;
  const EmptyBox({super.key, required this.title, required this.body, this.image = 'assets/mascot_search.webp', this.action});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Image.asset(image, width: 150),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: C.ink)),
          const SizedBox(height: 6),
          Text(body, textAlign: TextAlign.center, style: const TextStyle(color: C.sub, height: 1.4)),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ]),
      ),
    );
  }
}

/// Network thumbnail with a soft placeholder
class MemeThumb extends StatelessWidget {
  final String url;
  final double w, h, r;
  final String emoji;
  const MemeThumb(this.url, {super.key, this.w = 64, this.h = 64, this.r = 14, this.emoji = '😂'});
  @override
  Widget build(BuildContext context) {
    final ph = Container(color: C.card2, alignment: Alignment.center, child: Text(emoji, style: TextStyle(fontSize: w * .4)));
    return ClipRRect(
      borderRadius: BorderRadius.circular(r),
      child: SizedBox(
        width: w,
        height: h,
        child: url.isEmpty
            ? ph
            : Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => ph,
                loadingBuilder: (_, child, p) => p == null ? child : ph),
      ),
    );
  }
}

class Label extends StatelessWidget {
  final String text;
  const Label(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
        child: Text(text.toUpperCase(), style: const TextStyle(color: C.muted, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
      );
}

String compact(int n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
  return '$n';
}

const kSwatches = <int>[
  0xFFC8F560, 0xFFFFC83D, 0xFFFF7A1A, 0xFFFF3D6E, 0xFF2ED47A, 0xFF4FC3F7, 0xFF2EC4A6, 0xFFFFB347, 0xFF3A5BA0, 0xFFFF6B4A,
];

class SwatchPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const SwatchPicker({super.key, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 10, runSpacing: 10, children: [
      for (final c in kSwatches)
        GestureDetector(
          onTap: () => onChanged(c),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Color(c),
              shape: BoxShape.circle,
              border: Border.all(color: value == c ? C.ink : Colors.transparent, width: 3),
            ),
            child: value == c ? const Icon(Icons.check_rounded, color: C.night, size: 20) : null,
          ),
        ),
    ]);
  }
}
