import 'package:flutter/material.dart';
import 'package:aplec/models/event_model.dart';
import 'package:aplec/widgets/swipe_card.dart';

const _mockEvent = EventModel(
  id: '52587',
  title: 'Cultura digital',
  date: '01/01/2024',
  imageUrl:
      'https://agenda.cultura.gencat.cat/content/dam/agenda/ca/activitats/2024/01/24/055/annexos/cultura-digital.jpg',
  location: 'Barcelona',
  category: 'Altres',
);

class SwipeFeedScreen extends StatelessWidget {
  const SwipeFeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Descubrir')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: SwipeCard(event: _mockEvent),
        ),
      ),
    );
  }
}
