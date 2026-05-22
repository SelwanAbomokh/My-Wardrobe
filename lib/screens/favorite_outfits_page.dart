import 'dart:io';

import 'package:flutter/material.dart';

import '../section_card.dart';
import '../services/outfit_storage_service.dart';

class FavoriteOutfitsPage extends StatelessWidget {
  const FavoriteOutfitsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = OutfitStorageService();

    return Scaffold(
      appBar: AppBar(title: const Text('Favorite Outfits')),
      body: StreamBuilder(
        stream: service.streamFavoriteOutfits(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? const [];
          if (docs.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(20),
              child: SectionCard(
                title: 'No favorite outfits yet',
                subtitle: 'Tap Favorite on a look you want to keep close.',
                child: Text(
                  'Your favorite combinations will appear here.',
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data();
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(28),
                  onTap: () => _showOutfitDetails(
                    context,
                    title: 'Favorite Look ${index + 1}',
                    data: data,
                  ),
                  child: SectionCard(
                    title: 'Favorite Look ${index + 1}',
                    subtitle: 'Pinned styling combo',
                    child: Text(_buildOutfitLabel(data)),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _buildOutfitLabel(Map<String, dynamic> data) {
    final slotNames = ((data['slots'] as List?) ?? const [])
        .whereType<Map>()
        .map((slot) => slot['pieceName'])
        .whereType<String>()
        .where((value) => value.isNotEmpty)
        .toList();

    if (slotNames.isNotEmpty) {
      return slotNames.join(' • ');
    }

    return [
      data['topName'],
      data['bottomName'],
      data['shoesName'],
    ].whereType<String>().where((value) => value.isNotEmpty).join(' • ');
  }

  Future<void> _showOutfitDetails(
    BuildContext context, {
    required String title,
    required Map<String, dynamic> data,
  }) async {
    final slots = ((data['slots'] as List?) ?? const []).whereType<Map>().toList();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF221A32),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _buildOutfitLabel(data),
                    style: const TextStyle(color: Colors.black54, height: 1.5),
                  ),
                  const SizedBox(height: 18),
                  if (slots.isEmpty)
                    const Text('No slot details were saved for this outfit.')
                  else
                    ...slots.map(
                      (slot) => _FavoriteOutfitSlotDetails(
                        collectionName: (slot['collectionName'] as String?) ?? 'Collection',
                        pieceName: (slot['pieceName'] as String?) ?? 'No piece selected',
                        imagePath: (slot['pieceImageUrl'] as String?),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FavoriteOutfitSlotDetails extends StatelessWidget {
  const _FavoriteOutfitSlotDetails({
    required this.collectionName,
    required this.pieceName,
    required this.imagePath,
  });

  final String collectionName;
  final String pieceName;
  final String? imagePath;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SectionCard(
        title: collectionName,
        child: Row(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFFF8F5FC),
                borderRadius: BorderRadius.circular(18),
              ),
              clipBehavior: Clip.antiAlias,
              child: _buildImage(),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                pieceName,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF221A32),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage() {
    if (imagePath == null || imagePath!.isEmpty) {
      return const Icon(Icons.checkroom_rounded, color: Colors.deepPurple);
    }
    final path = imagePath!;
    final fallback =
        const Icon(Icons.checkroom_rounded, color: Colors.deepPurple);
    if (path.startsWith('http')) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      );
    }
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback,
    );
  }
}
