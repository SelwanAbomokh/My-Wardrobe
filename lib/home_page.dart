import 'package:flutter/material.dart';
import 'AddPiece_page.dart';
import 'app_config.dart';
import 'app_theme.dart';
import 'auth_service.dart';
import 'closet_repository.dart';
import 'collections_page.dart';
import 'donations_page.dart';
import 'screens/favorite_outfits_page.dart';
import 'screens/full_outfit_page.dart';
import 'screens/profile_page.dart';
import 'screens/saved_outfits_page.dart';
import 'section_card.dart';
import 'stat_chip.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final AuthService _authService = AuthService();
  int _selectedIndex = 0;

  static const _navItems = [
    _NavItemData('Home', Icons.home_outlined, Icons.home_rounded),
    _NavItemData(
      'Collections',
      Icons.folder_open_outlined,
      Icons.folder_open_rounded,
    ),
    _NavItemData(
      'Donations',
      Icons.volunteer_activism_outlined,
      Icons.volunteer_activism,
    ),
    _NavItemData(
      'Outfit',
      Icons.accessibility_new_outlined,
      Icons.accessibility_new_rounded,
    ),
  ];

  late final List<Widget> _screens = const [
    _HomeDashboard(),
    CollectionsPage(embedded: true),
    DonationsPage(embedded: true),
    FullOutfitPage(embedded: true),
  ];

  String get _title =>
      const ['Home', 'Collections', 'Donations', 'Full Outfit'][_selectedIndex];

  void _selectTab(int index) => setState(() => _selectedIndex = index);

  void _openPage(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _logout() async {
    if (!kDemoMode) await _authService.signOut();
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      appBar: AppBar(title: Text(_title)),
      drawer: AppDrawer(
        onProfile: () => _openPage(const ProfilePage()),
        onHome: () => _selectTab(0),
        onFullOutfit: () => _selectTab(3),
        onCollections: () => _selectTab(1),
        onSavedOutfits: () => _openPage(const SavedOutfitsPage()),
        onFavorites: () => _openPage(const FavoriteOutfitsPage()),
        onDonations: () => _selectTab(2),
        onLogout: _logout,
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: KeyedSubtree(
          key: ValueKey(_selectedIndex),
          child: _screens[_selectedIndex],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: _buildAddButton(),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildAddButton() {
    return Transform.translate(
      offset: const Offset(0, 8),
      child: Container(
        height: 72,
        width: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 6),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withValues(alpha: 0.28),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: () => _openPage(const AddPiecePage()),
          backgroundColor: AppTheme.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          child: const Icon(Icons.add_rounded, size: 30),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    final children = <Widget>[];
    for (var i = 0; i < _navItems.length; i++) {
      if (i == 2) children.add(const SizedBox(width: 74));
      final item = _navItems[i];
      children.add(
        Expanded(
          child: _NavItem(
            label: item.label,
            icon: item.icon,
            selectedIcon: item.selectedIcon,
            isSelected: _selectedIndex == i,
            onTap: () => _selectTab(i),
          ),
        ),
      );
    }

    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Container(
        height: 78,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(children: children),
      ),
    );
  }
}

class _HomeDashboard extends StatefulWidget {
  const _HomeDashboard();

  @override
  State<_HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<_HomeDashboard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        if (!mounted) return;
        ClosetRepository.instance.ensureInitialized();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(gradient: AppTheme.appGradient),
      child: SafeArea(
        child: AnimatedBuilder(
          animation: ClosetRepository.instance,
          builder: (context, _) {
            final repository = ClosetRepository.instance;
            final overviewRows = _buildOverviewRows(repository);

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Wardrobe Studio",
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Your closet, collections, and donation planning now live in one simple and clear app flow.",
                    style: TextStyle(fontSize: 15, color: Colors.black54),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF2D1E5F), Color(0xFF5F4BB6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Icon(
                                Icons.checkroom_rounded,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                repository.totalItems == 0
                                    ? "Start building your wardrobe."
                                    : "You have ${repository.totalItems} saved pieces ready to organize.",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          repository.totalItems == 0
                              ? "Add your first pieces, group them into collections, and manage donations in one place."
                              : "Use Collections to group your looks, Donations to share items, and Outfit to save combinations.",
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            StatChip(
                              label: "Closet Pieces",
                              value: '${repository.totalItems}',
                              color: Colors.white,
                            ),
                            StatChip(
                              label: "Donation Ready",
                              value: '${repository.donationReadyCount}',
                              color: const Color(0xFF8EEDC7),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SectionCard(
                    title: "Quick Overview",
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: overviewRows
                          .map(
                            (piece) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle,
                                    color: AppTheme.primary,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(piece)),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SectionCard(
                    title: "How To Navigate",
                    subtitle:
                        "Use the bottom bar to jump between your main wardrobe areas.",
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _TipRow(
                          icon: Icons.folder_open_rounded,
                          text:
                              'Collections for grouped looks and outfit planning.',
                        ),
                        _TipRow(
                          icon: Icons.volunteer_activism,
                          text: 'Donations for pieces you want to let go of.',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  List<String> _buildOverviewRows(ClosetRepository repository) {
    return repository.items.isEmpty
        ? const [
            'Add a few wardrobe pieces to start using collections and outfits.',
          ]
        : [
            '${repository.totalItems} total pieces saved in your wardrobe.',
            '${repository.donationReadyCount} pieces marked for donation.',
            '${repository.items.map((item) => item.collectionId).whereType<String>().toSet().length} collections currently connected to your closet.',
          ];
  }
}

class _TipRow extends StatelessWidget {
  const _TipRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppTheme.primary : Colors.black54;

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(isSelected ? selectedIcon : icon, color: color),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItemData {
  const _NavItemData(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.onProfile,
    required this.onHome,
    required this.onFullOutfit,
    required this.onCollections,
    required this.onSavedOutfits,
    required this.onFavorites,
    required this.onDonations,
    required this.onLogout,
  });

  final VoidCallback onProfile;
  final VoidCallback onHome;
  final VoidCallback onFullOutfit;
  final VoidCallback onCollections;
  final VoidCallback onSavedOutfits;
  final VoidCallback onFavorites;
  final VoidCallback onDonations;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFDFBFF), Color(0xFFF4F7FF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: AppTheme.buttonGradient,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.checkroom_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Wardrobe Menu',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF221A32),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Minimal tools for styling, saving, and managing your looks.',
                      style: TextStyle(color: Colors.black54, height: 1.45),
                    ),
                  ],
                ),
              ),
              const Divider(height: 20),
              _DrawerItem(
                icon: Icons.person_rounded,
                label: 'Profile',
                onTap: onProfile,
              ),
              _DrawerItem(
                icon: Icons.home_rounded,
                label: 'Home Page',
                onTap: onHome,
              ),
              _DrawerItem(
                icon: Icons.accessibility_new_rounded,
                label: 'Full Outfit',
                onTap: onFullOutfit,
              ),
              _DrawerItem(
                icon: Icons.folder_open_rounded,
                label: 'Collections',
                onTap: onCollections,
              ),
              _DrawerItem(
                icon: Icons.bookmark_rounded,
                label: 'Saved Outfits',
                onTap: onSavedOutfits,
              ),
              _DrawerItem(
                icon: Icons.favorite_rounded,
                label: 'Favorites',
                onTap: onFavorites,
              ),
              _DrawerItem(
                icon: Icons.volunteer_activism_rounded,
                label: 'Donations',
                onTap: onDonations,
              ),
              const Spacer(),
              const Divider(height: 20),
              _DrawerItem(
                icon: Icons.logout_rounded,
                label: 'Log Out',
                onTap: onLogout,
                destructive: true,
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? Colors.redAccent : const Color(0xFF221A32);

    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }
}
