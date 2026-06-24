import 'package:flutter/material.dart';
import 'circular_action_button.dart';

class HomeTopBar extends StatelessWidget {
  const HomeTopBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          CircularActionButton(
            icon: Icons.view_column_rounded, // Ícono similar a la cuadrícula asimétrica
            onPressed: () {},
          ),
          Row(
            children: [
              CircularActionButton(
                icon: Icons.onetwothree_rounded, // Ícono "123"
                onPressed: () {},
              ),
              const SizedBox(width: 12),
              CircularActionButton(
                icon: Icons.search_rounded,
                onPressed: () {},
              ),
              const SizedBox(width: 12),
              CircularActionButton(
                icon: Icons.menu_rounded,
                onPressed: () {},
              ),
            ],
          ),
        ],
      ),
    );
  }
}
