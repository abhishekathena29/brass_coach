import 'package:flutter/material.dart';

import '../../../../shared/widgets/panel.dart';
import '../../../../shared/widgets/screen_scroll.dart';
import '../../../../shared/widgets/screen_title.dart';
import '../../../practice/data/practice_store.dart';

class PracticeGardenPage extends StatelessWidget {
  const PracticeGardenPage({super.key, required this.store});
  final PracticeStore store;

  static const _decorations = <(String, String, int)>[
    ('flower', 'Little flower', 20),
    ('bird', 'Songbird', 40),
    ('tree', 'Music tree', 60),
    ('pond', 'Note pond', 80),
    ('cloud', 'Rose cloud', 100),
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => ScreenScroll(
      children: [
        const ScreenTitle(
          title: 'Practice garden',
          sub: 'Each practice grows your little world',
        ),
        Panel(
          tone: PanelTone.sage,
          child: Column(
            children: [
              Text(
                '🎼  ${store.data.gardenNotes} music notes',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Container(
                height: 170,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xffdfe8d6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Stack(
                  children: [
                    const Positioned(
                      left: 20,
                      top: 16,
                      child: Text('☁️', style: TextStyle(fontSize: 30)),
                    ),
                    const Positioned(
                      right: 30,
                      top: 28,
                      child: Text('☀️', style: TextStyle(fontSize: 28)),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        height: 72,
                        decoration: const BoxDecoration(
                          color: Color(0xffa9c29c),
                          borderRadius: BorderRadius.vertical(
                            bottom: Radius.circular(20),
                          ),
                        ),
                      ),
                    ),
                    for (var i = 0; i < _decorations.length; i++)
                      if (store.data.gardenPlacedItems.contains(
                        _decorations[i].$1,
                      ))
                        Positioned(
                          left: 20.0 + (i % 3) * 90,
                          bottom: 35,
                          child: Text(
                            _emoji(_decorations[i].$1),
                            style: const TextStyle(fontSize: 36),
                          ),
                        ),
                    if (store.data.gardenPlacedItems.isEmpty)
                      const Center(
                        child: Text(
                          'A quiet little garden 🌱',
                          style: TextStyle(color: Color(0xff40513f)),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Save a practice session to earn notes. First daily, weekly, and monthly sessions earn extra.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Garden decorations',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        for (final item in _decorations) ...[
          Card(
            child: ListTile(
              leading: Text(
                _emoji(item.$1),
                style: const TextStyle(fontSize: 28),
              ),
              title: Text(item.$2),
              subtitle: Text(
                store.data.gardenItemsOwned.contains(item.$1)
                    ? (store.data.gardenPlacedItems.contains(item.$1)
                          ? 'In your garden · tap to put away'
                          : 'Owned · tap to place')
                    : '${item.$3} music notes',
              ),
              trailing: store.data.gardenItemsOwned.contains(item.$1)
                  ? const Icon(Icons.check_circle_outline)
                  : const Icon(Icons.lock_outline),
              onTap: () async {
                try {
                  if (store.data.gardenItemsOwned.contains(item.$1)) {
                    await store.placeGardenItem(item.$1);
                  } else {
                    await store.purchaseGardenItem(item.$1, item.$3);
                    await store.placeGardenItem(item.$1);
                  }
                } catch (error) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          error.toString().replaceFirst('Bad state: ', ''),
                        ),
                      ),
                    );
                  }
                }
              },
            ),
          ),
        ],
      ],
    ),
  );

  static String _emoji(String id) => switch (id) {
    'flower' => '🌼',
    'bird' => '🐦',
    'tree' => '🌳',
    'pond' => '💧',
    _ => '🌸',
  };
}
