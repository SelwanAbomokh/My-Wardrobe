import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'app_config.dart';
import 'app_theme.dart';
import 'closet_item.dart';
import 'closet_repository.dart';
import 'models/donation_post.dart';
import 'notification_service.dart';
import 'section_card.dart';
import 'services/donation_message_service.dart';
import 'services/donation_post_service.dart';

class DonationsPage extends StatefulWidget {
  const DonationsPage({
    super.key,
    this.embedded = false,
  });

  final bool embedded;

  @override
  State<DonationsPage> createState() => _DonationsPageState();
}

class _DonationsPageState extends State<DonationsPage> {
  final DonationMessageService _donationMessageService = DonationMessageService();
  final DonationPostService _donationPostService = DonationPostService();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final List<DonationPost> _guestPosts = [];

  ClosetItem? _selectedPiece;
  bool _isPosting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _openCreateDonationPost() async {
    if (!kDemoMode && FirebaseAuth.instance.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to create a donation post.')),
      );
      return;
    }

    final pieces = ClosetRepository.instance.items;
    if (pieces.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add pieces first before creating a donation post.')),
      );
      return;
    }

    _selectedPiece = pieces.first;
    _titleController.text = _selectedPiece!.name;
    _descriptionController.text = _selectedPiece!.notes;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 26,
                      offset: const Offset(0, 18),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Create Donation Post',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF221A32),
                      ),
                    ),
                    const SizedBox(height: 18),
                    DropdownButtonFormField<ClosetItem>(
                      initialValue: _selectedPiece,
                      items: pieces
                          .map(
                            (piece) => DropdownMenuItem(
                              value: piece,
                              child: Text(piece.name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setModalState(() {
                          _selectedPiece = value;
                          _titleController.text = value.name;
                          _descriptionController.text = value.notes;
                        });
                      },
                      decoration: InputDecoration(
                        labelText: 'Choose Piece',
                        filled: true,
                        fillColor: const Color(0xFFF8F5FC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        labelText: 'Post Title',
                        filled: true,
                        fillColor: const Color(0xFFF8F5FC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _descriptionController,
                      minLines: 3,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: 'Description',
                        filled: true,
                        fillColor: const Color(0xFFF8F5FC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _isPosting
                            ? null
                            : () async {
                                final piece = _selectedPiece;
                                final title = _titleController.text.trim();
                                final description = _descriptionController.text.trim();

                                if (piece == null || title.isEmpty || description.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Choose a piece and fill in the post details.')),
                                  );
                                  return;
                                }

                                setState(() => _isPosting = true);
                                try {
                                  if (kDemoMode || FirebaseAuth.instance.currentUser == null) {
                                    final user = FirebaseAuth.instance.currentUser;
                                    setState(() {
                                      _guestPosts.insert(
                                        0,
                                        DonationPost(
                                          id: DateTime.now()
                                              .millisecondsSinceEpoch
                                              .toString(),
                                          userId: user?.uid ?? 'guest',
                                          userName: user?.displayName?.trim().isNotEmpty == true
                                              ? user!.displayName!.trim()
                                              : (user?.email?.split('@').first ?? 'You'),
                                          title: title,
                                          description: description,
                                          pieceId: piece.id,
                                          pieceName: piece.name,
                                          imagePath: piece.imagePath,
                                          imageBase64: piece.imageBase64,
                                          category: piece.category,
                                          condition: piece.notes,
                                          color: piece.color,
                                          season: piece.season,
                                          authorPhotoUrl: user?.photoURL,
                                          isDonated: piece.isDonationReady,
                                          createdAt: DateTime.now(),
                                          updatedAt: DateTime.now(),
                                        ),
                                      );
                                    });
                                  } else {
                                    await _donationPostService.createDonationPost(
                                      piece: piece,
                                      title: title,
                                      description: description,
                                    );
                                  }

                                  await NotificationService.instance.showNow(
                                    id: piece.id.hashCode,
                                    title: 'Donation post created',
                                    body: '$title is now live in your donation feed.',
                                  );

                                  if (!mounted || !context.mounted) return;
                                  Navigator.pop(context);
                                  ScaffoldMessenger.of(this.context).showSnackBar(
                                    const SnackBar(content: Text('Donation post created.')),
                                  );
                                } catch (error) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Could not create donation post: $error')),
                                  );
                                } finally {
                                  if (mounted) {
                                    setState(() => _isPosting = false);
                                  }
                                }
                              },
                        icon: _isPosting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.add_rounded),
                        label: const Text('Post'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    final body = AnimatedBuilder(
      animation: ClosetRepository.instance,
      builder: (context, _) {
        if (kDemoMode) {
          return _buildFeed(_guestPosts);
        }

        if (currentUser == null) {
          return _buildLoginState();
        }

        return StreamBuilder<List<DonationPost>>(
                stream: _donationPostService.streamDonationPosts(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _buildErrorState();
                  }
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final posts = snapshot.data ?? const <DonationPost>[];
                  return _buildFeed(posts);
                },
              );
      },
    );

    if (widget.embedded) {
      return Stack(
        children: [
          body,
          Positioned(
            right: 20,
            bottom: 18,
            child: FloatingActionButton(
              heroTag: 'donationPlusButton',
              onPressed: _openCreateDonationPost,
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              child: const Icon(Icons.add_rounded),
            ),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Donations'),
        backgroundColor: AppTheme.primary,
      ),
      body: body,
      floatingActionButton: FloatingActionButton(
        onPressed: _openCreateDonationPost,
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _buildFeed(List<DonationPost> posts) {
    return ListView(
      padding: EdgeInsets.fromLTRB(20, widget.embedded ? 20 : 20, 20, 120),
      children: [
        Row(
          children: [
            if (!kDemoMode && FirebaseAuth.instance.currentUser != null)
              OutlinedButton.icon(
                onPressed: _openInbox,
                icon: const Icon(Icons.mail_outline_rounded),
                label: const Text('Inbox'),
              ),
            const Spacer(),
            FilledButton.icon(
              onPressed: _openCreateDonationPost,
              icon: const Icon(Icons.add_rounded),
              label: const Text('New Donation Post'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: 'Donation Feed',
          subtitle: '${posts.length} post${posts.length == 1 ? '' : 's'} ready to share.',
          child: const Text(
            'Create a donation post from one of your saved wardrobe pieces. Each post controls its own donation status.',
          ),
        ),
        const SizedBox(height: 18),
        if (posts.isEmpty)
          const SectionCard(
            title: 'No donation posts yet',
            subtitle: 'Tap the plus button to turn one of your pieces into a donation post.',
            child: Text('Choose a saved piece, add a title and description, and it will appear here.'),
          )
        else
          ...posts.map(
            (post) => Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: _DonationPostCard(
                post: post,
                imageWidth: 720,
                onToggleDonated: (value) => _togglePostDonationStatus(post, value),
                onMessageDonator: () => _openMessageComposer(post),
                onOpenDetails: () => _openDonationDetails(post),
                onDelete: () => _deleteDonationPost(post),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _togglePostDonationStatus(
    DonationPost post,
    bool isDonated,
  ) async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (kDemoMode || currentUser == null) {
      final index = _guestPosts.indexWhere((item) => item.id == post.id);
      if (index == -1) return;
      setState(() {
        _guestPosts[index] = DonationPost(
          id: _guestPosts[index].id,
          userId: _guestPosts[index].userId,
          userName: _guestPosts[index].userName,
          title: _guestPosts[index].title,
          description: _guestPosts[index].description,
          pieceId: _guestPosts[index].pieceId,
          pieceName: _guestPosts[index].pieceName,
          imagePath: _guestPosts[index].imagePath,
          imageBase64: _guestPosts[index].imageBase64,
          category: _guestPosts[index].category,
          size: _guestPosts[index].size,
          condition: _guestPosts[index].condition,
          color: _guestPosts[index].color,
          season: _guestPosts[index].season,
          authorPhotoUrl: _guestPosts[index].authorPhotoUrl,
          isDonated: isDonated,
          createdAt: _guestPosts[index].createdAt,
          updatedAt: DateTime.now(),
        );
      });
      return;
    }

    await _donationPostService.updateDonationStatus(
      postId: post.id,
      isDonated: isDonated,
    );
  }

  Future<void> _openMessageComposer(DonationPost post) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    final ownerId = post.userId;

    if (currentUser == null || ownerId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to contact the donator.')),
      );
      return;
    }

    if (currentUser.uid == ownerId) {
      return;
    }

    await _openChatThread(
      ownerId: ownerId,
      ownerName: post.userName,
      postId: post.id,
      postTitle: post.title,
    );
  }

  Future<void> _openDonationDetails(DonationPost post) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    final isOwner = currentUser != null && currentUser.uid == post.userId;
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
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    post.title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF221A32),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if ((post.imageBase64?.isNotEmpty == true) ||
                      (post.imagePath?.isNotEmpty == true))
                    ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: SizedBox(
                        height: 260,
                        width: double.infinity,
                        child: _DonationPostImage(
                          imageWidth: 900,
                          imageBase64: post.imageBase64,
                          imagePath: post.imagePath,
                          fallbackLabel: post.pieceName ?? 'Piece',
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  _DetailLine(label: 'Piece', value: post.pieceName ?? 'Not set'),
                  _DetailLine(label: 'Description', value: post.description),
                  if ((post.category ?? '').isNotEmpty)
                    _DetailLine(label: 'Category', value: post.category!),
                  if ((post.size ?? '').isNotEmpty)
                    _DetailLine(label: 'Size', value: post.size!),
                  if ((post.condition ?? '').isNotEmpty)
                    _DetailLine(label: 'Condition', value: post.condition!),
                  _DetailLine(label: 'Owner', value: post.userName),
                  if (post.createdAt != null)
                    _DetailLine(
                      label: 'Created',
                      value:
                          '${post.createdAt!.year}-${post.createdAt!.month.toString().padLeft(2, '0')}-${post.createdAt!.day.toString().padLeft(2, '0')}',
                    ),
                  if (isOwner) ...[
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          Navigator.of(context).pop();
                          await _deleteDonationPost(post);
                        },
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('Delete Post'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _deleteDonationPost(DonationPost post) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (!kDemoMode && (currentUser == null || currentUser.uid != post.userId)) {
      return;
    }

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete donation post?'),
        content: const Text('Are you sure you want to delete this donation post?'),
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
      if (kDemoMode || currentUser == null) {
        setState(() {
          _guestPosts.removeWhere((item) => item.id == post.id);
        });
      } else {
        await _donationPostService.deleteDonationPost(postId: post.id);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Donation post deleted.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete donation post: $error')),
      );
    }
  }

  Widget _buildErrorState() {
    return const Padding(
      padding: EdgeInsets.all(20),
      child: SectionCard(
        title: 'Could not load donations',
        subtitle: 'Please try again in a moment.',
        child: Text(
          'The donation feed could not be loaded from Firebase right now.',
        ),
      ),
    );
  }

  Widget _buildLoginState() {
    return const Padding(
      padding: EdgeInsets.all(20),
      child: SectionCard(
        title: 'Please log in',
        subtitle: 'Sign in to create or browse donation posts.',
        child: Text(
          'Donation posts are loaded from Firebase, so this section needs an active account.',
        ),
      ),
    );
  }

  Future<void> _openInbox() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to view your inbox.')),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
            ),
            child: SizedBox(
              height: MediaQuery.of(sheetContext).size.height * 0.62,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Donation Inbox',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF221A32),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
                      stream: _donationMessageService.streamInboxChats(),
                      builder: (context, snapshot) {
                        final chats = snapshot.data ?? const [];
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }

                        if (snapshot.hasError) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                'Could not load inbox right now.\n${snapshot.error}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.black54,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          );
                        }

                        if (chats.isEmpty) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                'No chats yet. When someone contacts you about a donation post, the conversation will appear here.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.black54, height: 1.5),
                              ),
                            ),
                          );
                        }

                        return ListView.builder(
                          itemCount: chats.length,
                          itemBuilder: (context, index) {
                            final data = chats[index].data();
                            final participantNames =
                                (data['participantNames'] as Map<String, dynamic>? ?? const {});
                            String otherName = 'Chat';
                            for (final entry in participantNames.entries) {
                              if (entry.key != currentUser.uid) {
                                otherName = entry.value.toString();
                                break;
                              }
                            }
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () {
                                  final chatId = chats[index].id;
                                  final ownerId =
                                      (data['ownerId'] as String?) ?? '';
                                  final ownerName =
                                      (data['ownerName'] as String?) ?? otherName;
                                  final postId =
                                      (data['postId'] as String?) ?? '';
                                  final postTitle =
                                      (data['postTitle'] as String?) ??
                                      'Donation post';
                                  Navigator.of(sheetContext).pop();
                                  Future<void>.delayed(
                                    const Duration(milliseconds: 180),
                                    () {
                                      if (!mounted) return;
                                      _openChatThread(
                                        chatId: chatId,
                                        ownerId: ownerId,
                                        ownerName: ownerName,
                                        postId: postId,
                                        postTitle: postTitle,
                                      );
                                    },
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8F5FC),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        otherName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF221A32),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'About: ${(data['postTitle'] as String?) ?? 'Donation post'}',
                                        style: const TextStyle(color: Colors.black54),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        (data['lastMessage'] as String?) ?? '',
                                        style: const TextStyle(height: 1.5),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      },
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

  Future<void> _openChatThread({
    String? chatId,
    required String ownerId,
    required String ownerName,
    required String postId,
    required String postTitle,
  }) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final resolvedChatId =
        chatId ??
        _donationMessageService.buildChatId(
          postId: postId,
          ownerId: ownerId,
          otherUserId: currentUser.uid,
        );
    final controller = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
            ),
            child: SizedBox(
              height: MediaQuery.of(context).size.height * 0.72,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ownerId == currentUser.uid ? 'Chat' : 'Message Donator',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF221A32),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'About: $postTitle',
                    style: const TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: _donationMessageService.streamChatMessages(
                        resolvedChatId,
                      ),
                      builder: (context, snapshot) {
                        final messages = snapshot.data?.docs ?? const [];
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (messages.isEmpty) {
                          return const Center(
                            child: Text(
                              'No messages yet. Start the conversation here.',
                              style: TextStyle(color: Colors.black54),
                            ),
                          );
                        }

                        return ListView.builder(
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            final data = messages[index].data();
                            final isMine =
                                (data['senderId'] as String?) == currentUser.uid;
                            return Align(
                              alignment: isMine
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                constraints: const BoxConstraints(maxWidth: 280),
                                decoration: BoxDecoration(
                                  color: isMine
                                      ? const Color(0xFFEDE3FF)
                                      : const Color(0xFFF8F5FC),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (data['senderName'] as String?) ?? 'Someone',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF221A32),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      (data['message'] as String?) ?? '',
                                      style: const TextStyle(height: 1.5),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          minLines: 1,
                          maxLines: 4,
                          decoration: InputDecoration(
                            hintText: 'Write a message...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: () async {
                          if (controller.text.trim().isEmpty) return;
                          try {
                            await _donationMessageService.sendMessage(
                              ownerId: ownerId,
                              ownerName: ownerName,
                              postId: postId,
                              postTitle: postTitle,
                              message: controller.text.trim(),
                            );
                            controller.clear();
                          } catch (error) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Could not send message: $error'),
                              ),
                            );
                          }
                        },
                        child: const Text('Send'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    controller.dispose();
  }
}

class _DonationPostCard extends StatelessWidget {
  const _DonationPostCard({
    required this.post,
    required this.imageWidth,
    required this.onToggleDonated,
    required this.onMessageDonator,
    required this.onOpenDetails,
    required this.onDelete,
  });

  final DonationPost post;
  final int imageWidth;
  final ValueChanged<bool> onToggleDonated;
  final VoidCallback onMessageDonator;
  final VoidCallback onOpenDetails;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final authorName = post.userName;
    final authorPhotoUrl = post.authorPhotoUrl;
    final currentUser = FirebaseAuth.instance.currentUser;
    final isOwner = currentUser != null && post.userId == currentUser.uid;
    final isDonated = post.isDonated;

    return InkWell(
      borderRadius: BorderRadius.circular(30),
      onTap: onOpenDetails,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.07),
              blurRadius: 24,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: const Color(0xFFEDE7FF),
                    backgroundImage: authorPhotoUrl != null && authorPhotoUrl.isNotEmpty
                        ? NetworkImage(authorPhotoUrl)
                        : null,
                    child: authorPhotoUrl == null || authorPhotoUrl.isEmpty
                        ? Text(
                            authorName.characters.first.toUpperCase(),
                            style: const TextStyle(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          authorName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF221A32),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          post.title,
                          style: const TextStyle(color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                  if (isOwner)
                    IconButton(
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                ],
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 14),
                height: 300,
                width: double.infinity,
                color: const Color(0xFFF4F0FB),
                child: _DonationPostImage(
                  imageWidth: imageWidth,
                  imageBase64: post.imageBase64,
                  imagePath: post.imagePath,
                  fallbackLabel: post.pieceName ?? 'Piece',
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    post.pieceName ?? 'Piece',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF221A32),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _PostTag(label: post.category ?? 'Piece'),
                      _PostTag(label: post.color ?? 'Color'),
                      _PostTag(label: post.season ?? 'Season'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isDonated
                              ? const Color(0xFFEAF7EE)
                              : const Color(0xFFF6F1FF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          isDonated ? 'Donated' : 'Available',
                          style: TextStyle(
                            color: isDonated
                                ? const Color(0xFF1E7A3C)
                                : AppTheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (isOwner)
                        Row(
                          children: [
                            const Text(
                              'Donated',
                              style: TextStyle(
                                color: Colors.black54,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Switch.adaptive(
                              value: isDonated,
                              onChanged: onToggleDonated,
                            ),
                          ],
                        )
                      else if (currentUser != null)
                        TextButton.icon(
                          onPressed: onMessageDonator,
                          icon: const Icon(Icons.chat_bubble_outline_rounded),
                          label: const Text('Message Donator'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    post.description,
                    style: const TextStyle(height: 1.5, color: Colors.black87),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF221A32),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _DonationPostImage extends StatelessWidget {
  const _DonationPostImage({
    required this.imageWidth,
    required this.imageBase64,
    required this.imagePath,
    required this.fallbackLabel,
  });

  final int imageWidth;
  final String? imageBase64;
  final String? imagePath;
  final String fallbackLabel;

  @override
  Widget build(BuildContext context) {
    if (imageBase64 != null && imageBase64!.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(imageBase64!),
          fit: BoxFit.cover,
          cacheWidth: imageWidth,
          filterQuality: FilterQuality.low,
          gaplessPlayback: true,
          errorBuilder: (context, error, stackTrace) => _fallback(),
        );
      } catch (_) {
        return _fallback();
      }
    }

    if (imagePath != null && imagePath!.isNotEmpty) {
      return Image.file(
        File(imagePath!),
        fit: BoxFit.cover,
        cacheWidth: imageWidth,
        filterQuality: FilterQuality.low,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) => _fallback(),
      );
    }

    return _fallback();
  }

  Widget _fallback() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.checkroom_rounded, size: 48, color: AppTheme.primary),
          const SizedBox(height: 10),
          Text(
            fallbackLabel,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Color(0xFF221A32),
            ),
          ),
        ],
      ),
    );
  }
}

class _PostTag extends StatelessWidget {
  const _PostTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F0FB),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF4A4460),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
