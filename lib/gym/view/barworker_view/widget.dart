import 'package:flutter/material.dart';

const coral = Color(0xFFF2796B);
const teal = Color(0xFF3FC1A8);
const ink = Color(0xFF12263A);
const mint = Color(0xFFE6F5F0);

ThemeData buildTheme() => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: teal),
      scaffoldBackgroundColor: mint,
      appBarTheme:
          const AppBarTheme(backgroundColor: mint, foregroundColor: ink),
    );

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: child,
      );
}

Widget title(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
      child: Text(t,
          style: const TextStyle(
              fontSize: 26, fontWeight: FontWeight.w800, color: ink)),
    );

Widget tag(String t, Color bg, Color fg) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(t,
          style:
              TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: fg)),
    );

Widget bigButton(String t, VoidCallback? f, {Color c = coral}) => SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: c,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: f,
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
    );

final messengerKey = GlobalKey<ScaffoldMessengerState>();

// The key lets the message show even after the screen that sent it has closed.
void snack(BuildContext c, String m) => messengerKey.currentState
  ?..hideCurrentSnackBar()
  ..showSnackBar(
      SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));

final segStyle = SegmentedButton.styleFrom(
  backgroundColor: Colors.white,
  selectedBackgroundColor: teal,
  selectedForegroundColor: Colors.white,
  foregroundColor: Colors.grey.shade600,
  side: BorderSide.none,
);

final _stepBtn = IconButton.styleFrom(
  backgroundColor: Colors.white,
  foregroundColor: ink,
  side: const BorderSide(color: Color(0xFFDBE9E4)),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  fixedSize: const Size(44, 44),
);

class Stepper2 extends StatelessWidget {
  const Stepper2(
      {super.key,
      required this.label,
      required this.onMinus,
      required this.onPlus});
  final String label;
  final VoidCallback onMinus, onPlus;
  @override
  Widget build(BuildContext context) => Row(children: [
        IconButton.outlined(
            style: _stepBtn,
            onPressed: onMinus,
            icon: const Icon(Icons.remove)),
        Expanded(
            child: Center(
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800)))),
        IconButton.outlined(
            style: _stepBtn, onPressed: onPlus, icon: const Icon(Icons.add)),
      ]);
}
