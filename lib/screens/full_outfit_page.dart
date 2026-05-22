import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../closet_repository.dart';
import '../collections_service.dart';
import '../models/clothing_item.dart';
import '../models/outfit_model.dart';
import '../section_card.dart';
import '../services/outfit_storage_service.dart';

class FullOutfitPage extends StatefulWidget {
  const FullOutfitPage({
    super.key,
    this.embedded = false,
  });

  final bool embedded;

  @override
  State<FullOutfitPage> createState() => _FullOutfitPageState();
}

class _FullOutfitPageState extends State<FullOutfitPage> {
  final CollectionsService _collectionsService = CollectionsService();
  final OutfitStorageService _storageService = OutfitStorageService();

  final List<_OutfitSlotStateData> _slots = [];

  bool _isSaving = false;
  bool _isFavoriting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ClosetRepository.instance.ensureInitialized();
    });
    _resetDefaultSlots();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final body = AnimatedBuilder(
      animation: ClosetRepository.instance,
      builder: (context, _) {
        final clothingItems = ClosetRepository.instance.items
            .map(ClothingItem.fromClosetItem)
            .toList(growable: false);

        if (currentUser == null) {
          return _buildContent(
            collectionOptions: const [],
            clothingItems: clothingItems,
            showLoginState: true,
          );
        }

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _collectionsService.streamCollections(currentUser.uid),
          builder: (context, snapshot) {
            final collectionOptions = (snapshot.data?.docs ?? const [])
                .map(
                  (doc) => OutfitCollectionOption(
                    id: doc.id,
                    name: (doc.data()['name'] as String?) ?? 'Collection',
                  ),
                )
                .toList(growable: false);

            _normalizeSelectedCollections(collectionOptions);

            return _buildContent(
              collectionOptions: collectionOptions,
              clothingItems: clothingItems,
              isLoadingCollections:
                  snapshot.connectionState == ConnectionState.waiting,
              collectionsError: snapshot.hasError,
            );
          },
        );
      },
    );

    if (widget.embedded) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Full Outfit')),
      body: body,
    );
  }

  Widget _buildContent({
    required List<OutfitCollectionOption> collectionOptions,
    required List<ClothingItem> clothingItems,
    bool isLoadingCollections = false,
    bool collectionsError = false,
    bool showLoginState = false,
  }) {
    final selectedPieces = _buildSelectedPieces(clothingItems);
    final currentOutfit = _buildOutfitModel(selectedPieces);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, widget.embedded ? 20 : 16, 20, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.embedded) ...[
            const Text(
              'Full Outfit',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Color(0xFF221A32),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFFF7A7A)),
              ),
              child: const Text(
                'NEW SLOT-BASED OUTFIT PAGE',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFFB33939),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          OutfitActionButtons(
            isSaving: _isSaving,
            isFavoriting: _isFavoriting,
            onSave: () => _saveCurrentOutfit(context, currentOutfit),
            onFavorite: () => _favoriteCurrentOutfit(context, currentOutfit),
          ),
          const SizedBox(height: 18),
          if (showLoginState)
            const SectionCard(
              title: 'Please log in',
              subtitle: 'Sign in to build and save full outfits.',
              child: Text(
                'Your saved collections and pieces will appear here after login.',
              ),
            )
          else if (collectionsError)
            const SectionCard(
              title: 'Collections could not load',
              child: Text('Please try again in a moment.'),
            )
          else if (isLoadingCollections)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            ..._slots.asMap().entries.map((entry) {
              final index = entry.key;
              final slot = entry.value;
              final collectionPieces = slot.selectedCollectionId == null
                  ? const <ClothingItem>[]
                  : clothingItems
                        .where(
                          (item) => item.collectionId == slot.selectedCollectionId,
                        )
                        .toList(growable: false);
              final currentPiece = collectionPieces.isEmpty
                  ? null
                  : collectionPieces[slot.pieceIndex % collectionPieces.length];

              return OutfitCollectionSlotCard(
                key: ValueKey(slot.slotId),
                slotNumber: index + 1,
                options: collectionOptions,
                selectedCollectionId: slot.selectedCollectionId,
                selectedCollectionName: slot.selectedCollectionName,
                currentPiece: currentPiece,
                onCollectionChanged: (collectionId) {
                  OutfitCollectionOption? selected;
                  for (final option in collectionOptions) {
                    if (option.id == collectionId) {
                      selected = option;
                      break;
                    }
                  }
                  setState(() {
                    slot.selectedCollectionId = collectionId;
                    slot.selectedCollectionName = selected?.name;
                    slot.pieceIndex = 0;
                  });
                },
                onPrevious: () => _showPreviousPiece(slot, collectionPieces.length),
                onNext: () => _showNextPiece(slot, collectionPieces.length),
                onRemove: () => _removeSlot(slot.slotId),
                canRemove: _slots.length > 1,
              );
            }),
            FilledButton.icon(
              onPressed: _addSlot,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Collection'),
            ),
            const SizedBox(height: 18),
            _buildOutfitOverview(selectedPieces),
            if (collectionOptions.isEmpty) ...[
              const SizedBox(height: 18),
              const SectionCard(
                title: 'No saved collections yet',
                child: Text(
                  'Create collections first, then choose them here to build a full outfit.',
                ),
              ),
            ],
            if (clothingItems.isEmpty) ...[
              const SizedBox(height: 18),
              const SectionCard(
                title: 'Your outfit closet is still empty',
                subtitle: 'Add clothes first, then come back to build a full look.',
                child: Text(
                  'Once you add a few pieces, each selected collection will let you browse them here.',
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  void _resetDefaultSlots() {
    _slots
      ..clear()
      ..addAll(
        List.generate(4, (index) => _OutfitSlotStateData(slotId: 'slot_$index')),
      );
  }

  void _addSlot() {
    setState(() {
      _slots.add(
        _OutfitSlotStateData(
          slotId: 'slot_${DateTime.now().microsecondsSinceEpoch}',
        ),
      );
    });
  }

  void _removeSlot(String slotId) {
    if (_slots.length <= 1) return;
    setState(() {
      _slots.removeWhere((slot) => slot.slotId == slotId);
    });
  }

  void _normalizeSelectedCollections(List<OutfitCollectionOption> options) {
    final validIds = options.map((option) => option.id).toSet();
    for (final slot in _slots) {
      if (slot.selectedCollectionId != null &&
          !validIds.contains(slot.selectedCollectionId)) {
        slot.selectedCollectionId = null;
        slot.selectedCollectionName = null;
        slot.pieceIndex = 0;
      } else if (slot.selectedCollectionId != null) {
        for (final option in options) {
          if (option.id == slot.selectedCollectionId) {
            slot.selectedCollectionName = option.name;
            break;
          }
        }
      }
    }
  }

  List<_SelectedPieceSlot> _buildSelectedPieces(List<ClothingItem> clothingItems) {
    final selected = <_SelectedPieceSlot>[];

    for (final slot in _slots) {
      if (slot.selectedCollectionId == null || slot.selectedCollectionName == null) {
        continue;
      }

      final pieces = clothingItems
          .where((item) => item.collectionId == slot.selectedCollectionId)
          .toList(growable: false);

      final piece = pieces.isEmpty ? null : pieces[slot.pieceIndex % pieces.length];
      selected.add(
        _SelectedPieceSlot(
          collectionId: slot.selectedCollectionId!,
          collectionName: slot.selectedCollectionName!,
          piece: piece,
        ),
      );
    }

    return selected;
  }

  OutfitModel _buildOutfitModel(List<_SelectedPieceSlot> selectedPieces) {
    final slotModels = selectedPieces
        .map(
          (slot) => OutfitSlotModel(
            collectionId: slot.collectionId,
            collectionName: slot.collectionName,
            piece: slot.piece,
          ),
        )
        .toList(growable: false);

    final pieceIds = slotModels.map((slot) => slot.piece?.id ?? 'none').toList();
    final collectionIds = slotModels.map((slot) => slot.collectionId).toList();

    return OutfitModel(
      id: [...collectionIds, ...pieceIds].join('_'),
      slots: slotModels,
      collectionsUsed: collectionIds,
    );
  }

  Widget _buildOutfitOverview(List<_SelectedPieceSlot> selectedPieces) {
    return SectionCard(
      title: 'Current Outfit',
      child: selectedPieces.isEmpty
          ? const Text(
              'Choose collections for the slots above to start building your outfit.',
            )
          : Column(
              children: selectedPieces.map((slot) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1E8FF),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.checkroom_rounded,
                          color: AppTheme.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              slot.collectionName,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black45,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              slot.piece?.name ?? 'No piece selected yet',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF221A32),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  void _showNextPiece(_OutfitSlotStateData slot, int piecesCount) {
    if (piecesCount == 0) return;
    setState(() {
      slot.pieceIndex = (slot.pieceIndex + 1) % piecesCount;
    });
  }

  void _showPreviousPiece(_OutfitSlotStateData slot, int piecesCount) {
    if (piecesCount == 0) return;
    setState(() {
      slot.pieceIndex = (slot.pieceIndex - 1 + piecesCount) % piecesCount;
    });
  }

  Future<void> _saveCurrentOutfit(BuildContext context, OutfitModel outfit) async {
    if (outfit.slots.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose at least one collection first.')),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to save outfits.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await _storageService.saveOutfit(outfit);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Outfit saved successfully.')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save outfit: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _favoriteCurrentOutfit(
    BuildContext context,
    OutfitModel outfit,
  ) async {
    if (outfit.slots.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose at least one collection first.')),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to favorite outfits.')),
      );
      return;
    }

    setState(() => _isFavoriting = true);
    try {
      await _storageService.favoriteOutfit(
        OutfitModel(
          id: outfit.id,
          slots: outfit.slots,
          collectionsUsed: outfit.collectionsUsed,
          isFavorite: true,
        ),
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Outfit added to favorites.')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not favorite outfit: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isFavoriting = false);
      }
    }
  }
}

class _OutfitSlotStateData {
  _OutfitSlotStateData({
    required this.slotId,
  });

  final String slotId;
  String? selectedCollectionId;
  String? selectedCollectionName;
  int pieceIndex = 0;
}

class _SelectedPieceSlot {
  const _SelectedPieceSlot({
    required this.collectionId,
    required this.collectionName,
    required this.piece,
  });

  final String collectionId;
  final String collectionName;
  final ClothingItem? piece;
}

class OutfitActionButtons extends StatelessWidget {
  const OutfitActionButtons({
    super.key,
    required this.onSave,
    required this.onFavorite,
    this.isSaving = false,
    this.isFavoriting = false,
  });

  final Future<void> Function() onSave;
  final Future<void> Function() onFavorite;
  final bool isSaving;
  final bool isFavoriting;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: isSaving || isFavoriting ? null : onSave,
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primary,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            icon: isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.bookmark_border_rounded),
            label: const Text('Save Outfit'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: isSaving || isFavoriting ? null : onFavorite,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            icon: isFavoriting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.favorite_border_rounded),
            label: const Text('Favorite'),
          ),
        ),
      ],
    );
  }
}

class OutfitCollectionOption {
  const OutfitCollectionOption({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;
}

class OutfitCollectionSlotCard extends StatelessWidget {
  const OutfitCollectionSlotCard({
    super.key,
    required this.slotNumber,
    required this.options,
    required this.selectedCollectionId,
    required this.selectedCollectionName,
    required this.currentPiece,
    required this.onCollectionChanged,
    required this.onPrevious,
    required this.onNext,
    required this.onRemove,
    required this.canRemove,
  });

  final int slotNumber;
  final List<OutfitCollectionOption> options;
  final String? selectedCollectionId;
  final String? selectedCollectionName;
  final ClothingItem? currentPiece;
  final ValueChanged<String?> onCollectionChanged;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onRemove;
  final bool canRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  selectedCollectionName?.trim().isNotEmpty == true
                      ? selectedCollectionName!
                      : 'Outfit Slot $slotNumber',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF221A32),
                  ),
                ),
              ),
              if (canRemove)
                IconButton(
                  onPressed: onRemove,
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Remove slot',
                ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: options.any((option) => option.id == selectedCollectionId)
                ? selectedCollectionId
                : null,
            decoration: InputDecoration(
              labelText: 'Choose collection',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            items: options
                .map(
                  (option) => DropdownMenuItem<String>(
                    value: option.id,
                    child: Text(option.name),
                  ),
                )
                .toList(),
            onChanged: onCollectionChanged,
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F5FC),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                _ArrowButton(
                  icon: Icons.chevron_left_rounded,
                  onTap: currentPiece == null ? null : onPrevious,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: currentPiece == null
                      ? const _EmptyPreview()
                      : _SlotPiecePreview(piece: currentPiece!),
                ),
                const SizedBox(width: 10),
                _ArrowButton(
                  icon: Icons.chevron_right_rounded,
                  onTap: currentPiece == null ? null : onNext,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Ink(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: onTap == null ? Colors.white54 : Colors.white,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: onTap == null ? Colors.black26 : AppTheme.primary,
        ),
      ),
    );
  }
}

class _EmptyPreview extends StatelessWidget {
  const _EmptyPreview();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 132,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(
            Icons.checkroom_rounded,
            color: AppTheme.primary,
            size: 34,
          ),
          SizedBox(height: 10),
          Text(
            'No pieces in this collection yet.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.black54,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SlotPiecePreview extends StatelessWidget {
  const _SlotPiecePreview({required this.piece});

  final ClothingItem piece;

  @override
  Widget build(BuildContext context) {
    final bytes = piece.decodedImageBytes;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 132,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          clipBehavior: Clip.antiAlias,
          child: bytes != null
              ? Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true)
              : piece.imageFile != null
                  ? Image.file(
                      File(piece.imageFile!.path),
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.low,
                      gaplessPlayback: true,
                      errorBuilder: (context, error, stackTrace) =>
                          const _SlotPlaceholder(),
                    )
                  : const _SlotPlaceholder(),
        ),
        const SizedBox(height: 10),
        Text(
          piece.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: Color(0xFF221A32),
          ),
        ),
      ],
    );
  }
}

class _SlotPlaceholder extends StatelessWidget {
  const _SlotPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(
        Icons.checkroom_rounded,
        color: AppTheme.primary,
        size: 40,
      ),
    );
  }
}
