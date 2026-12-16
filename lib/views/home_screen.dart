import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../Database/model.dart';
import '../Provider/language.dart';
import '../Provider/ledger.dart';
import '../color_scheme.dart';
import '../widgets/drawer.dart';
import 'add_customer.dart';
import 'customer_detail.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  String _searchQuery = '';
  bool _isSearchingContacts = false;
  bool _isLoadingContacts = false;
  List<Contact> _phoneContacts = [];

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _toggleContactSearch() async {
    if (_isSearchingContacts) {
      setState(() {
        _isSearchingContacts = false;
        _searchController.clear();
        _searchQuery = '';
      });
      return;
    }

    setState(() {
      _isSearchingContacts = true;
      _isLoadingContacts = true;
      _searchController.clear();
      _searchQuery = '';
    });

    _searchFocusNode.requestFocus();

    try {
      final hasPermission =
      await FlutterContacts.requestPermission(readonly: true);
      if (hasPermission) {
        final contacts =
        await FlutterContacts.getContacts(withProperties: true);
        if (mounted) {
          setState(() {
            _phoneContacts =
                contacts.where((c) => c.phones.isNotEmpty).toList();
            _isLoadingContacts = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _isSearchingContacts = false;
            _isLoadingContacts = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Contacts permission denied')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSearchingContacts = false;
          _isLoadingContacts = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load contacts: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<LedgerProvider>(context);
    final langProvider = Provider.of<LanguageProvider>(context);
    final t = langProvider.localizations;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: FutureBuilder<String?>(
          future: provider.getShopProfileName(),
          builder: (context, snapshot) {
            final shopName = snapshot.data;
            return Text(
              (shopName != null && shopName.isNotEmpty)
                  ? shopName
                  : t.shopTitle,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            );
          },
        ),
        backgroundColor: AppColors.primaryDark,
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      endDrawer: const AppDrawer(),
      body: Column(
        children: [
          _buildHeader(provider, t),
          Expanded(
            child: _isSearchingContacts
                ? _buildPhoneContactsList()
                : _buildKhataCustomersList(provider, t),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddCustomerScreen()),
          );
        },
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Add Customer',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  // ---------------- Gradient header: total dues + search ----------------
  Widget _buildHeader(LedgerProvider provider, dynamic t) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      decoration: const BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FutureBuilder<double>(
            future: provider.getTotalMarketDue(),
            builder: (context, snapshot) {
              final total = snapshot.data ?? 0.0;
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.totalDues,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            t.currency(total),
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                      border:
                      Border.all(color: Colors.white.withOpacity(0.3)),
                    ),
                    child: const Icon(
                      Icons.monetization_on_outlined,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          _buildSearchField(),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: w),
    );

    return TextField(
      controller: _searchController,
      focusNode: _searchFocusNode,
      onChanged: (value) {
        setState(() {
          _searchQuery = value.trim().toLowerCase();
        });
      },
      decoration: InputDecoration(
        hintText: _isSearchingContacts
            ? 'Type contact name or phone number...'
            : 'Search by name, phone, city...',
        hintStyle: TextStyle(color: AppColors.textHint, fontSize: 14),
        prefixIcon: Icon(
          _isSearchingContacts ? Icons.contact_phone_rounded : Icons.search,
          color: AppColors.primary,
        ),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_searchQuery.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.clear, color: Colors.grey),
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _searchQuery = '';
                  });
                },
              ),
            Container(
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                color: _isSearchingContacts
                    ? AppColors.primary.withOpacity(0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: IconButton(
                icon: Icon(
                  _isSearchingContacts
                      ? Icons.close_rounded
                      : Icons.contacts_rounded,
                  color: AppColors.primary,
                ),
                tooltip: _isSearchingContacts
                    ? 'Back to Khata Customers'
                    : 'Search Phone Contacts',
                onPressed: _toggleContactSearch,
              ),
            ),
          ],
        ),
        contentPadding:
        const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        filled: true,
        fillColor: Colors.white,
        border: border(Colors.transparent),
        enabledBorder: border(
          _isSearchingContacts ? AppColors.primaryLight : Colors.transparent,
          _isSearchingContacts ? 2 : 1,
        ),
        focusedBorder: border(AppColors.primaryLight, 2),
      ),
    );
  }

  // ---------------- Phone contacts list ----------------
  Widget _buildPhoneContactsList() {
    if (_isLoadingContacts) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    final filteredContacts = _phoneContacts.where((contact) {
      if (_searchQuery.isEmpty) return true;
      final name = contact.displayName.toLowerCase();
      final matchesPhone = contact.phones.any(
            (p) => p.number
            .replaceAll(RegExp(r'\s+|-'), '')
            .contains(_searchQuery),
      );
      return name.contains(_searchQuery) || matchesPhone;
    }).toList();

    if (filteredContacts.isEmpty) {
      return Center(
        child: Text(
          'No matching phone contacts found',
          style: TextStyle(color: AppColors.textMuted),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Phone Contacts',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
              _countChip('Total: ${filteredContacts.length}'),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
            itemCount: filteredContacts.length,
            itemBuilder: (context, index) {
              final contact = filteredContacts[index];
              final name = contact.displayName;
              final phone = contact.phones.first.number;

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: _cardDecoration(),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primary.withOpacity(0.1),
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  title: Text(name,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(phone),
                  trailing: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.person_add, size: 16),
                    label:
                    const Text('Add', style: TextStyle(fontSize: 12)),
                    onPressed: () {
                      setState(() {
                        _isSearchingContacts = false;
                        _searchController.clear();
                        _searchQuery = '';
                      });
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddCustomerScreen(
                            initialName: name,
                            initialPhone: phone,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ---------------- Khata customers list ----------------
  Widget _buildKhataCustomersList(LedgerProvider provider, dynamic t) {
    return StreamBuilder<List<Customer>>(
      stream: provider.watchCustomers(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.people_outline,
                    size: 52,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  t.noCustomers,
                  style: TextStyle(
                    fontSize: 16,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          );
        }

        final allCustomers = snapshot.data!;
        final customers = allCustomers.where((c) {
          if (_searchQuery.isEmpty) return true;
          final name = c.name?.toLowerCase() ?? '';
          final area = c.area?.toLowerCase() ?? '';
          final city = c.city?.toLowerCase() ?? '';
          final phone = c.phone?.toLowerCase() ?? '';
          return name.contains(_searchQuery) ||
              area.contains(_searchQuery) ||
              city.contains(_searchQuery) ||
              phone.contains(_searchQuery);
        }).toList();

        if (customers.isEmpty) {
          return Center(
            child: Text(
              'No matching customers found',
              style: TextStyle(color: AppColors.textMuted),
            ),
          );
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Customers',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  _countChip('Total: ${customers.length}'),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                itemCount: customers.length,
                itemBuilder: (context, index) {
                  final customer = customers[index];
                  return CustomerTile(
                    customer: customer,
                    provider: provider,
                    t: t,
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _countChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
          fontSize: 12,
        ),
      ),
    );
  }
}

BoxDecoration _cardDecoration() {
  return BoxDecoration(
    color: AppColors.card,
    borderRadius: BorderRadius.circular(16),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.05),
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
    ],
  );
}

class CustomerTile extends StatelessWidget {
  final Customer customer;
  final LedgerProvider provider;
  final dynamic t;

  const CustomerTile({
    super.key,
    required this.customer,
    required this.provider,
    required this.t,
  });

  Future<void> _makePhoneCall(BuildContext context, String phoneNumber) async {
    final cleanPhone = phoneNumber.trim();
    if (cleanPhone.isEmpty) return;

    final Uri launchUri = Uri(scheme: 'tel', path: cleanPhone);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(
        launchUri,
        mode: LaunchMode.externalApplication,
      );
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open phone dialer')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final customerName = customer.name ?? '';
    final customerArea = customer.area ?? '';
    final customerCity = customer.city ?? '';
    final customerPhone = customer.phone ?? '';
    final String? imagePath = customer.imagePath;
    final bool hasImage = imagePath != null &&
        imagePath.isNotEmpty &&
        File(imagePath).existsSync();

    return Dismissible(
      key: Key(customer.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.due,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Colors.white,
          size: 28,
        ),
      ),
      confirmDismiss: (direction) async {
        return await showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text('Delete Customer'),
              content: Text(
                  'Are you sure you want to permanently delete "$customerName"? All records and transactions will be removed.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                  child: const Text('Delete'),
                ),
              ],
            );
          },
        );
      },
      onDismissed: (direction) async {
        await provider.deleteCustomer(customer.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Deleted $customerName successfully')),
          );
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: _cardDecoration(),
        child: FutureBuilder<double>(
          future: provider.getCustomerDue(customer.id),
          builder: (context, dueSnapshot) {
            final due = dueSnapshot.data ?? 0.0;
            final bool hasDue = due > 0;
            final Color statusColor =
            hasDue ? AppColors.due : AppColors.clear;

            return ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CustomerDetailScreen(customer: customer),
                  ),
                );
              },
              leading: CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primary.withOpacity(0.1),
                backgroundImage:
                hasImage ? FileImage(File(imagePath)) as ImageProvider : null,
                child: !hasImage
                    ? Text(
                  customerName.isNotEmpty
                      ? customerName[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                    fontSize: 18,
                  ),
                )
                    : null,
              ),
              title: Text(
                customerName,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.textDark),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6.0),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (customerArea.isNotEmpty) _buildTag(customerArea),
                    if (customerCity.isNotEmpty) _buildTag(customerCity),
                    if (customerPhone.isNotEmpty)
                      _buildTag(
                        customerPhone,
                        isPhone: true,
                        onTap: () => _makePhoneCall(context, customerPhone),
                      ),
                  ],
                ),
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    t.currency(due),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      hasDue ? 'Due' : 'Clear',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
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

  Widget _buildTag(String label,
      {bool isPhone = false, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: isPhone
              ? AppColors.primary.withOpacity(0.08)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isPhone) ...[
              const Icon(Icons.phone_outlined,
                  size: 10, color: AppColors.primary),
              const SizedBox(width: 3),
            ],
            Text(
              label,
              style: TextStyle(
                color: isPhone ? AppColors.primary : Colors.grey.shade700,
                fontSize: 11,
                decoration:
                isPhone ? TextDecoration.underline : TextDecoration.none,
                fontWeight: isPhone ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
