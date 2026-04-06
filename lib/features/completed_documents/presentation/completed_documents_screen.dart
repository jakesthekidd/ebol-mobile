import 'package:flutter/material.dart';

class CompletedDocumentsScreen extends StatelessWidget {
  const CompletedDocumentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F4F7),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2474BB),
        automaticallyImplyLeading: false,
        title: const Text(
          'Completed',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontFamily: 'Roboto',
          ),
        ),
      ),
      body: const Center(
        child: Text(
          'Completed documents — coming soon',
          style: TextStyle(color: Color(0xFF666666), fontFamily: 'Roboto'),
        ),
      ),
    );
  }
}
