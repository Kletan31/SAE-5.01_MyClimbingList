import 'package:flutter/material.dart';

class MessageErreur extends StatelessWidget {
  final String message;

  const MessageErreur({super.key, required this.message});

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true, // lu par le lecteur d'écran dès qu'il apparaît
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      );
}
