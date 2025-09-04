import 'package:flutter/material.dart';
import 'package:invoice_animation/receipt_painter.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Paper Roll Animation',
      theme: ThemeData(primarySwatch: Colors.blue, fontFamily: 'Roboto'),
      home: ReceiptPrinterDemoPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}
