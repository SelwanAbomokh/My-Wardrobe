import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'app_theme.dart';
import 'categories_service.dart';
import 'closet_item.dart';
import 'closet_repository.dart';
import 'collections_service.dart';
import 'notification_service.dart';
import 'section_card.dart';
import 'widgets/collection_name_dialog.dart';

class AddPiecePage extends StatefulWidget {
  const AddPiecePage({
    super.key,
    this.initialCollectionId,
    this.initialCollectionName,
  });

  final String? initialCollectionId;
  final String? initialCollectionName;

  @override
  State<AddPiecePage> createState() => _AddPiecePageState();
}

class _AddPiecePageState extends State<AddPiecePage> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController notesController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final CollectionsService _collectionsService = CollectionsService();
  final CategoriesService _categoriesService = CategoriesService();

  final List<String> _suggestedCategories = const [
    'Top',
    'Bottom',
    'Dress',
    'Shoes',
    'Outerwear',
    'Accessory',
  ];
  final List<String> _occasions = const ['School', 'Casual', 'Event', 'Sport'];
  final List<String> _seasons = const [
    'All Season',
    'Spring',
    'Summer',
    'Winter',
  ];
  final List<String> _colors = const [
    'Neutral',
    'Black',
    'Blue',
    'Rose',
    'Green',
    'White',
  ];

  String selectedOccasion = 'School';
  String selectedSeason = 'All Season';
  String selectedColor = 'Neutral';
  String? _selectedCollectionId;
  String? _selectedCollectionName;
  String? _selectedCategoryId;
  String? _selectedCategoryName;
  String? imagePath;
  bool _isSaving = false;
  bool _bootstrappedDefaults = false;

  @override
  void initState() {
    super.initState();
    _selectedCollectionId = widget.initialCollectionId;
    _selectedCollectionName = widget.initialCollectionName;
    _selectedCategoryName = _suggestedCategories.first;
    _selectedCategoryId = _suggestedIdFor(_suggestedCategories.first);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null || _bootstrappedDefaults) return;
      _bootstrappedDefaults = true;
      await _collectionsService.ensureDefaultCollections(userId: currentUser.uid);
    });
  }

  Future<void> _captureImage(ImageSource source) async {
    final result = await _picker.pickImage(
      source: source,
      imageQuality: 30,
      maxWidth: 640,
      maxHeight: 640,
    );
    if (result == null || !mounted) return;

    setState(() {
      imagePath = result.path;
    });
  }

  Future<void> _createCategory() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to save categories.')),
      );
      return;
    }

    final name = await CollectionNameDialog.show(
      context,
      title: 'New Category',
      actionLabel: 'Save',
      hintText: 'Category name',
    );

    if (name == null || name.trim().isEmpty || !mounted) {
      return;
    }

    try {
      final categoryId = await _categoriesService.addCategory(
        userId: currentUser.uid,
        name: name,
      );

      if (!mounted) return;
      setState(() {
        _selectedCategoryId = categoryId;
        _selectedCategoryName = name.trim();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${name.trim()} saved')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the category.')),
      );
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final previewWidth = (MediaQuery.of(context).size.width * 2).round();

    if (currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Add New Piece')),
        body: const Center(
          child: Text('Please log in to add pieces.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add New Piece'),
        backgroundColor: AppTheme.primary,
      ),
      body: StreamBuilder(
        stream: _collectionsService.streamCollections(currentUser.uid),
        builder: (
          context,
          AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> collectionsSnapshot,
        ) {
          return StreamBuilder(
            stream: _categoriesService.streamCategories(currentUser.uid),
            builder: (
              context,
              AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> categoriesSnapshot,
            ) {
              final collectionDocs =
                  collectionsSnapshot.data?.docs ??
                  <QueryDocumentSnapshot<Map<String, dynamic>>>[];
              final categoryOptions = _buildCategoryOptions(
                categoriesSnapshot.data?.docs ??
                    <QueryDocumentSnapshot<Map<String, dynamic>>>[],
              );

              _syncSelections(collectionDocs, categoryOptions);

              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    SectionCard(
                      title: 'Capture Your Piece',
                      subtitle:
                          'Use the camera now or add a photo from the gallery.',
                      child: Column(
                        children: [
                          Container(
                            height: 220,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF6F1FF),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: AppTheme.primary),
                            ),
                            child: imagePath == null
                                ? const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_a_photo,
                                        size: 44,
                                        color: AppTheme.primary,
                                      ),
                                      SizedBox(height: 10),
                                      Text(
                                        'Add a clear photo for better previews.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: AppTheme.primary),
                                      ),
                                    ],
                                  )
                                : ClipRRect(
                                    borderRadius: BorderRadius.circular(24),
                                    child: Image.file(
                                      File(imagePath!),
                                      fit: BoxFit.cover,
                                      cacheWidth: previewWidth,
                                      filterQuality: FilterQuality.low,
                                      gaplessPlayback: true,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                        return Center(
                                          child: Text(
                                            imagePath!,
                                            textAlign: TextAlign.center,
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      _captureImage(ImageSource.gallery),
                                  icon: const Icon(Icons.photo_library_outlined),
                                  label: const Text('Gallery'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () =>
                                      _captureImage(ImageSource.camera),
                                  icon: const Icon(Icons.camera_alt_outlined),
                                  label: const Text('Camera'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    SectionCard(
                      title: 'Piece Details',
                      subtitle:
                          'Choose where this piece belongs and save your own category if needed.',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: nameController,
                            decoration: InputDecoration(
                              hintText: 'Enter piece name',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            initialValue: _currentCollectionValue(collectionDocs),
                            decoration: InputDecoration(
                              labelText: 'Collection',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            items: collectionDocs
                                .map(
                                  (doc) => DropdownMenuItem<String>(
                                    value: doc.id,
                                    child: Text(
                                      (doc.data()['name'] as String?) ??
                                          'Untitled Collection',
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              Map<String, dynamic>? selectedData;
                              for (final doc in collectionDocs) {
                                if (doc.id == value) {
                                  selectedData = doc.data();
                                  break;
                                }
                              }
                              setState(() {
                                _selectedCollectionId = value;
                                _selectedCollectionName =
                                    selectedData?['name'] as String?;
                              });
                            },
                          ),
                          if (collectionDocs.isEmpty) ...[
                            const SizedBox(height: 10),
                            const Text(
                              'Create a collection first, then come back to place this piece inside it.',
                              style: TextStyle(color: Colors.black54),
                            ),
                          ],
                          const SizedBox(height: 14),
                          CategoryPicker(
                            options: categoryOptions,
                            selectedCategoryId: _selectedCategoryId,
                            onSelected: (option) {
                              setState(() {
                                _selectedCategoryId = option?.id;
                                _selectedCategoryName = option?.name;
                              });
                            },
                            onAddCategory: _createCategory,
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _buildDropdown(
                                  value: selectedOccasion,
                                  label: 'Occasion',
                                  items: _occasions,
                                  onChanged: (value) => setState(
                                    () => selectedOccasion = value!,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildDropdown(
                                  value: selectedSeason,
                                  label: 'Season',
                                  items: _seasons,
                                  onChanged: (value) => setState(
                                    () => selectedSeason = value!,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _buildDropdown(
                            value: selectedColor,
                            label: 'Color Story',
                            items: _colors,
                            onChanged: (value) =>
                                setState(() => selectedColor = value!),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: notesController,
                            minLines: 3,
                            maxLines: 4,
                            decoration: InputDecoration(
                              hintText: 'Notes, styling ideas, or fit details',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        onPressed: _isSaving
                            ? null
                            : _savePiece,
                        child: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Save Piece',
                                style: TextStyle(fontSize: 16),
                              ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  List<CategoryOption> _buildCategoryOptions(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final options = <CategoryOption>[
      ..._suggestedCategories.map(
        (name) => CategoryOption(
          id: _suggestedIdFor(name),
          name: name,
        ),
      ),
    ];

    for (final doc in docs) {
      final name = (doc.data()['name'] as String?)?.trim();
      if (name == null || name.isEmpty) continue;
      if (options.any(
        (option) => option.name.toLowerCase() == name.toLowerCase(),
      )) {
        continue;
      }
      options.add(CategoryOption(id: doc.id, name: name, isSaved: true));
    }

    return options;
  }

  void _syncSelections(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> collectionDocs,
    List<CategoryOption> categoryOptions,
  ) {
    if (_selectedCollectionId == null && collectionDocs.isNotEmpty) {
      final doc = collectionDocs.first;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _selectedCollectionId != null) return;
        setState(() {
          _selectedCollectionId = doc.id;
          _selectedCollectionName = doc.data()['name'] as String?;
        });
      });
    }

    final selectedCategoryExists = categoryOptions.any(
      (option) => option.id == _selectedCategoryId,
    );
    if (!selectedCategoryExists && categoryOptions.isNotEmpty) {
      final option = categoryOptions.first;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          _selectedCategoryId = option.id;
          _selectedCategoryName = option.name;
        });
      });
    }
  }

  String? _currentCollectionValue(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> collectionDocs,
  ) {
    if (collectionDocs.any((doc) => doc.id == _selectedCollectionId)) {
      return _selectedCollectionId;
    }
    return null;
  }

  Future<void> _savePiece() async {
    final name = nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a name.')),
      );
      return;
    }

    if (_selectedCollectionId == null || _selectedCollectionName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose a collection.')),
      );
      return;
    }

    if (_selectedCategoryName == null || _selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose a category.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      String? imageBase64;
      if (imagePath != null) {
        final bytes = await File(imagePath!).readAsBytes();
        imageBase64 = base64Encode(bytes);
      }

      final pieceId = DateTime.now().millisecondsSinceEpoch.toString();

      await ClosetRepository.instance.addItem(
        ClosetItem(
          id: pieceId,
          name: name,
          category: _selectedCategoryName!,
          categoryId: _selectedCategoryId,
          categoryName: _selectedCategoryName,
          collectionId: _selectedCollectionId,
          collectionName: _selectedCollectionName,
          color: selectedColor,
          occasion: selectedOccasion,
          season: selectedSeason,
          notes: notesController.text.trim(),
          imagePath: imagePath,
          imageBase64: imageBase64,
        ),
      );

      await NotificationService.instance.showNow(
        id: 1,
        title: 'Piece added successfully',
        body: '$name is now part of ${_selectedCollectionName!}.',
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Piece saved to your wardrobe')),
      );
      Navigator.pop(context);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _buildDropdown({
    required String value,
    required String label,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      items: items
          .map((item) => DropdownMenuItem(value: item, child: Text(item)))
          .toList(),
      onChanged: onChanged,
    );
  }

  String _suggestedIdFor(String name) => 'suggested_${name.toLowerCase()}';
}

class CategoryOption {
  const CategoryOption({
    required this.id,
    required this.name,
    this.isSaved = false,
  });

  final String id;
  final String name;
  final bool isSaved;
}

class CategoryPicker extends StatelessWidget {
  const CategoryPicker({
    super.key,
    required this.options,
    required this.selectedCategoryId,
    required this.onSelected,
    required this.onAddCategory,
  });

  final List<CategoryOption> options;
  final String? selectedCategoryId;
  final ValueChanged<CategoryOption?> onSelected;
  final VoidCallback onAddCategory;

  @override
  Widget build(BuildContext context) {
    final selectedExists = options.any(
      (option) => option.id == selectedCategoryId,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Category',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF221A32),
                ),
              ),
            ),
            TextButton.icon(
              onPressed: onAddCategory,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add New'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: selectedExists ? selectedCategoryId : null,
          decoration: InputDecoration(
            labelText: 'Choose category',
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
          onChanged: (value) {
            final option = value == null
                ? null
                : options.firstWhere((item) => item.id == value);
            onSelected(option);
          },
        ),
      ],
    );
  }
}
