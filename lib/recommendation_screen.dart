import 'package:flutter/material.dart';

class RecommendationScreen extends StatelessWidget {
  const RecommendationScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Safety Recommendation'),
        backgroundColor: Colors.pinkAccent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Current Location: Your Place'),
            const SizedBox(height: 20),
            Card(
              color: Colors.green.shade50,
              child: ListTile(
                title: const Text('Recommended Route'),
                subtitle: const Text('Duration: 15 min'),
                trailing: const Icon(Icons.star, color: Colors.orange),
              ),
            ),
            const SizedBox(height: 10),
            Card(
              color: Colors.orange.shade50,
              child: ListTile(
                title: const Text('Alternative Route'),
                subtitle: const Text('Duration: 25 min'),
                trailing: const Icon(Icons.star_half, color: Colors.orange),
              ),
            ),
            const Spacer(),
            Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/feedback');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pinkAccent,
                ),
                child: const Text('View Feedback'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
