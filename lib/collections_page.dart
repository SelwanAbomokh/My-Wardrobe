import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'AddPiece_page.dart';
import 'app_theme.dart';
import 'closet_item.dart';
import 'closet_repository.dart';
import 'collections_service.dart';
import 'section_card.dart';
import 'widgets/collection_name_dialog.dart';

class CollectionsPage extends StatefulWidget {
  const CollectionsPage({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<CollectionsPage> createState() => _CollectionsPageState();
}

class _CollectionsPageState extends State<CollectionsPage> {
  final CollectionsService _collectionsService = CollectionsService();
  bool _creatingDefaults = false;
  String? _initializedForUserId;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) _ensureDefaultCollections(user.uid);

    final content = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFF9F5FF), Color(0xFFF3F8FF), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: user == null
          ? const Center(child: Text('Please log in to view collections.'))
          : _buildCollectionsStream(user.uid),
    );

    if (widget.embedded) return content;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Collections',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: content,
    );
  }

  Widget _buildCollectionsStream(String userId) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _collectionsService.streamCollections(userId),
      builder: (_, snapshot) {
        if (snapshot.hasError) {
          return const _StatusCard(
            title: 'Collections could not load',
            message: 'Please try again in a moment.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting ||
            _creatingDefaults) {
          return const Center(child: CircularProgressIndicator());
        }

        final collections = snapshot.data?.docs ?? const [];
        return AnimatedBuilder(
          animation: ClosetRepository.instance,
          builder: (_, __) => ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              20,
              widget.embedded ? 20 : 104,
              20,
              28,
            ),
            children: [
              _buildHeader(userId, collections.length),
              const SizedBox(height: 18),
              if (collections.isEmpty)
                const _StatusCard(
                  title: 'No collections yet',
                  message:
                      'Create your first collection to start organizing your wardrobe.',
                )
              else
                ...collections.map(
                  (collection) => _buildCollectionCard(userId, collection),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(String userId, int collectionsCount) {
    return SectionCard(
      title: 'Collections',
      subtitle:
          'Browse each collection piece by piece and keep every look organized in one place.',
      trailing: FilledButton.icon(
        onPressed: () => _showCollectionNameDialog(userId: userId),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Collection'),
      ),
      child: Row(
        children: [
          _SummaryChip(label: 'Collections', value: '$collectionsCount'),
          const SizedBox(width: 10),
          _SummaryChip(
            label: 'Pieces',
            value: '${ClosetRepository.instance.totalItems}',
          ),
        ],
      ),
    );
  }

  Widget _buildCollectionCard(
    String userId,
    QueryDocumentSnapshot<Map<String, dynamic>> collection,
  ) {
    final name = _collectionName(collection.data()['name'] as String?);
    return CollectionCard(
      key: ValueKey(collection.id),
      collectionName: name,
      pieces: ClosetRepository.instance.byCollectionId(collection.id),
      onOpenPieceDetails: _openPieceDetails,
      onRename: () => _showCollectionNameDialog(
        userId: userId,
        collectionId: collection.id,
        initialName: name,
      ),
      onDelete: () => _confirmDeleteCollection(
        userId: userId,
        collectionId: collection.id,
        collectionName: name,
      ),
      onAddPiece: () =>
          _openAddPiecePage(collectionId: collection.id, collectionName: name),
    );
  }

  String _collectionName(String? value) =>
      value?.trim().isNotEmpty == true ? value!.trim() : 'Untitled Collection';

  void _ensureDefaultCollections(String userId) {
    if (_initializedForUserId == userId || _creatingDefaults) return;

    _initializedForUserId = userId;
    _creatingDefaults = true;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await _collectionsService.ensureDefaultCollections(userId: userId);
      } finally {
        if (mounted) {
          setState(() {
            _creatingDefaults = false;
          });
        } else {
          _creatingDefaults = false;
        }
      }
    });
  }

  Future<void> _showCollectionNameDialog({
    required String userId,
    String? collectionId,
    String initialName = '',
  }) async {
    final name = await CollectionNameDialog.show(
      context,
      title: collectionId == null ? 'New Collection' : 'Rename Collection',
      actionLabel: collectionId == null ? 'Create' : 'Save',
      initialValue: initialName,
    );

    if (name == null || name.trim().isEmpty || !mounted) return;

    try {
      await (collectionId == null
          ? _collectionsService.addCollection(userId: userId, name: name)
          : _collectionsService.updateCollection(
              userId: userId,
              collectionId: collectionId,
              name: name,
            ));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Collection Added successfully')),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            collectionId == null ? 'Collection created' : 'Collection renamed',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save the collection right now.'),
        ),
      );
    }
  }

  Future<void> _confirmDeleteCollection({
    required String userId,
    required String collectionId,
    required String collectionName,
  }) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Collection'),
        content: Text('Are you sure you want to delete "$collectionName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (shouldDelete != true) return;

    try {
      await _collectionsService.deleteCollection(
        userId: userId,
        collectionId: collectionId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Collection deleted')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not delete the collection right now.'),
        ),
      );
    }
  }

  Future<void> _openAddPiecePage({
    required String collectionId,
    required String collectionName,
  }) async {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddPiecePage(
          initialCollectionId: collectionId,
          initialCollectionName: collectionName,
        ),
      ),
    );
  }

  Future<void> _openPieceDetails(ClosetItem piece) async {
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
                    piece.name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF221A32),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 220,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F5FC),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _buildPieceImage(piece),
                  ),
                  const SizedBox(height: 18),
                  _PieceDetailLine(
                    label: 'Category',
                    value: piece.categoryName ?? piece.category,
                  ),
                  _PieceDetailLine(
                    label: 'Collection',
                    value: piece.collectionName ?? 'Not set',
                  ),
                  _PieceDetailLine(label: 'Color', value: piece.color),
                  _PieceDetailLine(label: 'Occasion', value: piece.occasion),
                  _PieceDetailLine(label: 'Season', value: piece.season),
                  _PieceDetailLine(label: 'Size', value: 'Not set'),
                  _PieceDetailLine(
                    label: 'Notes',
                    value: piece.notes.trim().isEmpty
                        ? 'No details added yet.'
                        : piece.notes,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPieceImage(ClosetItem piece) {
    final bytes = piece.decodedImageBytes;
    if (bytes != null) {
      return Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true);
    }
    if (piece.imagePath != null && piece.imagePath!.isNotEmpty) {
      return Image.file(
        File(piece.imagePath!),
        fit: BoxFit.cover,
        filterQuality: FilterQuality.low,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => _piecePlaceholder(),
      );
    }
    return _piecePlaceholder();
  }

  Widget _piecePlaceholder() {
    return const Center(
      child: Icon(Icons.checkroom_rounded, size: 44, color: AppTheme.primary),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F1FF),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF221A32),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: Colors.black54,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3ECFF),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.folder_open_rounded,
                  color: AppTheme.primary,
                  size: 34,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF221A32),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CollectionCard extends StatefulWidget {
  const CollectionCard({
    super.key,
    required this.collectionName,
    required this.pieces,
    required this.onOpenPieceDetails,
    required this.onRename,
    required this.onDelete,
    required this.onAddPiece,
  });

  final String collectionName;
  final List<ClosetItem> pieces;
  final ValueChanged<ClosetItem> onOpenPieceDetails;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  final VoidCallback onAddPiece;

  @override
  State<CollectionCard> createState() => _CollectionCardState();
}

class _CollectionCardState extends State<CollectionCard> {
  int _currentIndex = 0;

  @override
  void didUpdateWidget(covariant CollectionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pieces.isEmpty || _currentIndex >= widget.pieces.length) {
      _currentIndex = 0;
    }
  }

  void _showPrevious() {
    if (widget.pieces.isEmpty) return;
    setState(() {
      _currentIndex =
          (_currentIndex - 1 + widget.pieces.length) % widget.pieces.length;
    });
  }

  void _showNext() {
    if (widget.pieces.isEmpty) return;
    setState(() {
      _currentIndex = (_currentIndex + 1) % widget.pieces.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final piece = widget.pieces.isEmpty ? null : widget.pieces[_currentIndex];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 24,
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
                  widget.collectionName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF221A32),
                  ),
                ),
              ),
              IconButton(
                onPressed: widget.onRename,
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                onPressed: widget.onDelete,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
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
                _CollectionArrowButton(
                  icon: Icons.chevron_left_rounded,
                  onPressed: piece == null ? null : _showPrevious,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: piece == null
                      ? _EmptyCollectionState(onAddPiece: widget.onAddPiece)
                      : _CollectionPiecePreview(
                          piece: piece,
                          onTap: () => widget.onOpenPieceDetails(piece),
                        ),
                ),
                const SizedBox(width: 10),
                _CollectionArrowButton(
                  icon: Icons.chevron_right_rounded,
                  onPressed: piece == null ? null : _showNext,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                widget.pieces.isEmpty
                    ? '0 pieces'
                    : '${_currentIndex + 1} of ${widget.pieces.length}',
                style: const TextStyle(
                  color: Colors.black54,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: widget.onAddPiece,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Piece'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CollectionArrowButton extends StatelessWidget {
  const _CollectionArrowButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon),
        color: AppTheme.primary,
      ),
    );
  }
}

class _EmptyCollectionState extends StatelessWidget {
  const _EmptyCollectionState({required this.onAddPiece});

  final VoidCallback onAddPiece;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 150),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.checkroom_rounded,
                color: AppTheme.primary,
                size: 30,
              ),
            ),
            const SizedBox(height: 10),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                'No pieces in this collection yet.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF4A4460),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CollectionPiecePreview extends StatelessWidget {
  const _CollectionPiecePreview({required this.piece, required this.onTap});

  final ClosetItem piece;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
            ),
            clipBehavior: Clip.antiAlias,
            child: _buildImage(),
          ),
          const SizedBox(height: 12),
          Text(
            piece.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF221A32),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            piece.categoryName ?? piece.category,
            style: const TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _buildImage() {
    final bytes = piece.decodedImageBytes;
    if (bytes != null) {
      return Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true);
    }
    if (piece.imagePath != null && piece.imagePath!.isNotEmpty) {
      return Image.file(
        File(piece.imagePath!),
        fit: BoxFit.cover,
        filterQuality: FilterQuality.low,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return const Center(
      child: Icon(Icons.checkroom_rounded, size: 44, color: AppTheme.primary),
    );
  }
}

class _PieceDetailLine extends StatelessWidget {
  const _PieceDetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.black45,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF221A32),
            ),
          ),
        ],
      ),
    );
  }
}
