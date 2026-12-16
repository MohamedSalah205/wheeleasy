import 'package:flutter/material.dart';

class FaceAuthenticationScreen extends StatelessWidget {
  const FaceAuthenticationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color.fromARGB(255, 71, 68, 255),
              Color.fromARGB(255, 64, 251, 189),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Login or Register ',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 30),
              _buildAuthButton('Register User', Icons.arrow_forward, () {
                // Handle Register User
              }),
              const SizedBox(height: 20),
              _buildAuthButton('Authenticate User', Icons.arrow_forward, () {
                // Handle Authenticate User
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAuthButton(String text, IconData icon, VoidCallback onPressed) {
    return Container(
      width: 300,
      height: 60,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 5,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              text,
              style: const TextStyle(
                fontSize: 18,
                color: Colors.black,
              ),
            ),
            CircleAvatar(
              backgroundColor: Colors.green,
              child: Icon(icon, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
