import 'package:flutter/material.dart';
import 'package:khata_app/widgets/settings_screen.dart';
import 'package:provider/provider.dart';

import '../Provider/language.dart';
import '../Provider/ledger.dart';
import '../color_scheme.dart';
import '../views/Permenent_Records.dart';
import '../views/login_screen.dart';

class AppDrawer extends StatefulWidget {
  const AppDrawer({super.key});

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _showShopProfileDialog(
      BuildContext context,
      LedgerProvider provider,
      ) async {
    final rootContext = Navigator.of(context, rootNavigator: true).context;
    final existingShopName = await provider.getShopProfileName();

    if (!rootContext.mounted) return;

    if (existingShopName != null && existingShopName.isNotEmpty) {
      // Already created -> Show notice that it cannot be changed or deleted
      showDialog(
        context: rootContext,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Shop Profile Locked'),
          content: Text(
            'Your shop name is permanently set to: "$existingShopName". It cannot be changed or deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'OK',
                style: TextStyle(color: AppColors.primary),
              ),
            ),
          ],
        ),
      );
      return;
    }

    // Not created yet -> Allow one-time entry
    final controller = TextEditingController();
    showDialog(
      context: rootContext,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Setup Shop Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Enter your shop name. Once saved, it is permanent and cannot be edited or deleted.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: 'Shop Name',
                floatingLabelStyle: const TextStyle(color: AppColors.primary),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.8,
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: AppColors.textHint)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isEmpty) return;

              final success = await provider.saveShopProfile(name);
              if (!ctx.mounted || !rootContext.mounted) return;

              Navigator.pop(ctx); // Close input dialog

              if (success) {
                _showRestartCountdownDialog(rootContext);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ).whenComplete(() => controller.dispose());
  }

  void _showRestartCountdownDialog(BuildContext context) {
    int secondsRemaining = 5;
    bool started = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          if (!started) {
            started = true;
            Future<void> tick() async {
              while (secondsRemaining > 1) {
                await Future.delayed(const Duration(seconds: 1));
                if (!dialogContext.mounted || !ctx.mounted) return;
                setDialogState(() => secondsRemaining--);
              }
              await Future.delayed(const Duration(seconds: 1));
              if (!dialogContext.mounted || !ctx.mounted) return;

              final nav = Navigator.of(dialogContext, rootNavigator: true);
              nav.pop(); // Close countdown dialog

              if (!context.mounted) return;
              Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
              );
            }

            tick();
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text('Shop Profile Saved!'),
            content: Text(
              'App will restart automatically in $secondsRemaining seconds to apply your shop name...',
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final ledgerProvider = Provider.of<LedgerProvider>(context);
    final t = langProvider.localizations;
    final username = ledgerProvider.currentUsername;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: Drawer(
        backgroundColor: AppColors.card,
        child: Column(
          children: [
            _buildHeader(t, username),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _menuItem(
                    icon: Icons.store_mall_directory_outlined,
                    title: 'Shop Profile',
                    onTap: () async {
                      Navigator.pop(context); // Close drawer
                      await _showShopProfileDialog(context, ledgerProvider);
                    },
                  ),
                  _menuItem(
                    icon: Icons.archive_outlined,
                    title: 'Records',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PermanentRecordsScreen(),
                        ),
                      );
                    },
                  ),
                  _menuItem(
                    icon: Icons.settings_outlined,
                    title: 'Settings',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SettingsScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: _menuItem(
                  icon: Icons.logout,
                  title: 'Logout',
                  color: AppColors.due,
                  onTap: () {
                    ledgerProvider.logout();
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                          (route) => false,
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(dynamic t, String? username) {
    return Container(
      width: double.infinity,
      height: 190 + MediaQuery.of(context).padding.top,
      decoration: const BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.only(
          bottomRight: Radius.circular(28),
        ),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          bottomRight: Radius.circular(28),
        ),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final val = _controller.value;
            return Stack(
              children: [
                // Animated floating circle 1
                Positioned(
                  right: -25 + (val * 10),
                  top: -25 + (val * 15),
                  child: CircleAvatar(
                    radius: 65 + (val * 5),
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                // Animated floating circle 2
                Positioned(
                  right: 30 - (val * 12),
                  bottom: -40 + (val * 10),
                  child: CircleAvatar(
                    radius: 45 - (val * 4),
                    backgroundColor: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
                // Main Content
                child!,
              ],
            );
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Icon(
                    Icons.menu_book_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  t.drawerHeaderTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 8),
                // Displays the signed-in username badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.account_circle,
                        color: Colors.white,
                        size: 15,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          username ?? t.drawerHeaderSub,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _menuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color color = AppColors.primary,
  }) {
    final isLogout = color == AppColors.due;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: isLogout ? AppColors.due : AppColors.textDark,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}