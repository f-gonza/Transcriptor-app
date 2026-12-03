import 'package:flutter/material.dart';
import 'package:transcripcion_app/pages/screens/homeScreen.dart';

class Homepage extends StatefulWidget {
  const Homepage({super.key});

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(backgroundColor: Color(0xFFBF678E), body: Homescreen()),
    );
  }
}
