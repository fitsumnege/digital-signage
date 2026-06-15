import 'package:flutter/material.dart';
import 'package:marquee/marquee.dart';

class TickerTape extends StatelessWidget {
  final String message;

  const TickerTape({
    super.key,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(8.0),
      decoration: BoxDecoration(
        color: Colors.amber,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            decoration: const BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(8),
                bottomLeft: Radius.circular(8),
              ),
            ),
            alignment: Alignment.center,
            child: const Text(
              "LATEST UPDATES",
              style: TextStyle(
                color: Colors.amber, 
                fontWeight: FontWeight.bold, 
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            child: Marquee(
              text: message,
              style: const TextStyle(
                color: Colors.black, 
                fontSize: 16, 
                fontWeight: FontWeight.bold,
              ),
              scrollAxis: Axis.horizontal,
              crossAxisAlignment: CrossAxisAlignment.center,
              blankSpace: 80.0,
              velocity: 50.0,
            ),
          ),
        ],
      ),
    );
  }
}