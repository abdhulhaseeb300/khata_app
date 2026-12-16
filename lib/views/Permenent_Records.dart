import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../Database/model.dart';
import '../Provider/ledger.dart';
import '../Provider/language.dart';
import '../color_scheme.dart';

class PermanentRecordsScreen extends StatefulWidget {
  const PermanentRecordsScreen({super.key});

  @override
  State<PermanentRecordsScreen> createState() => _PermanentRecordsScreenState();
}

class _PermanentRecordsScreenState extends State<PermanentRecordsScreen> {
  bool _isSelectionMode = false;
  final Set<String> _selectedIds = <String>{};

  Stream<List<PermanentCustomerRecord>>? _recordsStream;
  String? _boundUsername;

  Stream<List<PermanentCustomerRecord>> _getRecordsStream(
      LedgerProvider provider,
      ) {
    final currentUser = provider.currentUsername;
    if (_recordsStream == null || _boundUsername != currentUser) {
      _boundUsername = currentUser;
      _recordsStream = provider.watchPermanentRecords();
    }
    return _recordsStream!;
  }

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      if (!_isSelectionMode) {
        _selectedIds.clear();
      }
    });
  }

  void _toggleRecordSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  InputDecoration _fieldDecoration(String label) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c, width: w),
    );

    return InputDecoration(
      labelText: label,
      floatingLabelStyle: const TextStyle(color: AppColors.primary),
      filled: true,
      fillColor: AppColors.background,
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      border: border(Colors.transparent),
      enabledBorder: border(Colors.grey.shade300),
      focusedBorder: border(AppColors.primary, 1.8),
    );
  }

  void _showDeleteSelectedDialog(
      BuildContext context,
      LedgerProvider provider,
      List<String> idsToDelete,
      ) {
    if (idsToDelete.isEmpty) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Delete Selected Records?',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Permanently delete ${idsToDelete.length} selected record${idsToDelete.length == 1 ? '' : 's'}?',
          style: TextStyle(color: AppColors.textMuted, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: AppColors.textHint)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.due,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              await provider.deletePermanentRecords(idsToDelete);
              if (!mounted) return;
              setState(() {
                _selectedIds.removeAll(idsToDelete);
                _isSelectionMode = false;
              });
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(
      BuildContext context,
      PermanentCustomerRecord record,
      LedgerProvider provider,
      ) {
    final nameController = TextEditingController(text: record.name);
    final phoneController = TextEditingController(text: record.phone ?? '');
    final cityController = TextEditingController(text: record.city ?? '');
    final areaController = TextEditingController(text: record.area ?? '');
    final noteController = TextEditingController(text: record.note ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Edit Customer Record',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: _fieldDecoration('Customer Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: cityController,
                decoration: _fieldDecoration('City'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: areaController,
                decoration: _fieldDecoration('Area'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                decoration: _fieldDecoration('Description / Note'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: _fieldDecoration('Phone Number'),
              ),
            ],
          ),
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
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              if (nameController.text.trim().isNotEmpty) {
                await provider.updatePermanentRecord(
                  record.id,
                  nameController.text.trim(),
                  phoneController.text.trim(),
                  cityController.text.trim(),
                  areaController.text.trim(),
                  noteController.text.trim(),
                );
                if (context.mounted) Navigator.pop(ctx);
              }
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  double _calculateDue(List<Transaction> txs) {
    double due = 0.0;
    for (final tx in txs) {
      if (tx.isCredit) {
        due += tx.amount;
      } else {
        due -= tx.amount;
      }
    }
    return due;
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<LedgerProvider>(context, listen: false);
    final t = Provider.of<LanguageProvider>(context).localizations;
    final recordsStream = _getRecordsStream(provider);
    final selectedList = _selectedIds.toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isSelectionMode
              ? 'Select to Delete (${selectedList.length})'
              : 'Records',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppColors.primaryDark,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        scrolledUnderElevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        ),
        actions: [
          if (_isSelectionMode && selectedList.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_forever, color: Colors.white),
              tooltip: 'Delete Selected',
              onPressed: () =>
                  _showDeleteSelectedDialog(context, provider, selectedList),
            ),
          IconButton(
            icon: Icon(
              _isSelectionMode ? Icons.close : Icons.delete_outline,
              color: Colors.white,
            ),
            tooltip: _isSelectionMode ? 'Cancel' : 'Delete Records',
            onPressed: _toggleSelectionMode,
          ),
        ],
      ),
      body: StreamBuilder<List<PermanentCustomerRecord>>(
        stream: recordsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final records = snapshot.data ?? const <PermanentCustomerRecord>[];
          if (records.isEmpty) {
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
                      Icons.archive_outlined,
                      size: 52,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No  records found.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 16),
                  ),
                ],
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
                      _isSelectionMode
                          ? 'Check the records you want to delete'
                          : 'Records',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Total: ${records.length}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: records.length,
                  itemBuilder: (context, index) {
                    final record = records[index];
                    final isChecked = _selectedIds.contains(record.id);

                    final date = record.createdAt;
                    final formattedDate =
                        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
                        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Material(
                        color: isChecked
                            ? AppColors.primary.withOpacity(0.05)
                            : AppColors.card,
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          onTap: _isSelectionMode
                              ? () => _toggleRecordSelection(record.id)
                              : null,
                          leading: _isSelectionMode
                              ? Checkbox(
                            value: isChecked,
                            activeColor: AppColors.due,
                            onChanged: (_) =>
                                _toggleRecordSelection(record.id),
                          )
                              : CircleAvatar(
                            radius: 22,
                            backgroundColor:
                            AppColors.primary.withOpacity(0.1),
                            child: Text(
                              record.name.isNotEmpty
                                  ? record.name[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                                fontSize: 18,
                              ),
                            ),
                          ),
                          title: Text(
                            record.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppColors.textDark,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                StreamBuilder<List<Transaction>>(
                                  stream: provider.watchTransactions(record.id),
                                  builder: (context, txSnapshot) {
                                    final due = _calculateDue(
                                      txSnapshot.data ?? const [],
                                    );
                                    final hasDue = due > 0;
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.account_balance_wallet_outlined,
                                            size: 15,
                                            color: hasDue
                                                ? AppColors.due
                                                : AppColors.clear,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Text(
                                                '${t.currentBalance}: ${t.currency(due)}',
                                                maxLines: 1,
                                                softWrap: false,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                  color: hasDue
                                                      ? AppColors.due
                                                      : AppColors.clear,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                                _infoRow(
                                  Icons.location_on_outlined,
                                  'City: ${record.city ?? 'N/A'} | Area: ${record.area ?? 'N/A'}',
                                ),
                                _infoRow(
                                  Icons.phone_outlined,
                                  'Phone: ${record.phone ?? 'N/A'}',
                                ),
                                _infoRow(
                                  Icons.schedule_outlined,
                                  'Added on: $formattedDate',
                                ),
                              ],
                            ),
                          ),
                          isThreeLine: true,
                          trailing: _isSelectionMode
                              ? null
                              : Container(
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.edit_outlined,
                                color: AppColors.primary,
                              ),
                              tooltip: 'Edit Record',
                              onPressed: () => _showEditDialog(
                                context,
                                record,
                                provider,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}