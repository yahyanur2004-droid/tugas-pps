import 'package:flutter/material.dart';

void bukaHalaman(BuildContext context, Widget page) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => Scaffold(body: page)));
}

void gantiHalaman(BuildContext context, Widget page) {
  Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(builder: (_) => Scaffold(body: page)),
  );
}
