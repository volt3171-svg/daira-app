import 'package:flutter/material.dart';
import 'widgets.dart';

void main() => runApp(const _P());

class _P extends StatelessWidget {
  const _P();
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        home: const Scaffold(backgroundColor: kBgDark, body: Center(child: DairaAvatar(name: 'ABDO', size: 95))),
      );
}
