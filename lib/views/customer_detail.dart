import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';

import '../Database/model.dart';
import '../Provider/language.dart';
import '../Provider/ledger.dart';
import '../color_scheme.dart';
import '../wa/helper/helper.dart';
import '../widgets/transaction_tile.dart';

class CustomerDetailScreen extends StatelessWidget {
  final Customer customer;
  const CustomerDetailScreen({super.key, required this.customer});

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

  void _showAddDialog(BuildContext context, bool isCredit) {
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    final t =
        Provider.of<LanguageProvider>(context, listen: false).localizations;
    List<File> selectedTransactionImages = [];
    bool sendOnWhatsApp = isCredit;
    final Color accent = isCredit ? AppColors.due : AppColors.clear;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) {
          Future<void> pickTransactionImage() async {
            final picker = ImagePicker();
            try {
              final pickedFile = await picker.pickImage(
                source: ImageSource.camera,
                imageQuality: 80,
              );
              if (pickedFile != null) {
                setStateDialog(() {
                  selectedTransactionImages.add(File(pickedFile.path));
                });
              }
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Failed to capture image: $e')),
              );
            }
          }

          return AlertDialog(
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isCredit
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    color: accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isCredit ? t.giveCreditTitle : t.receivePaymentTitle,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: _fieldDecoration(t.amount),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteController,
                    decoration: _fieldDecoration(t.noteDetails),
                  ),
                  const SizedBox(height: 16),

                  // Using a horizontal scrollable Row instead of ListView inside scroll view
                  SizedBox(
                    height: 52,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: pickTransactionImage,
                            icon: const Icon(Icons.camera_alt_outlined,
                                size: 18),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.primary),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            label: Text(selectedTransactionImages.isEmpty
                                ? 'Take Photo'
                                : 'Add Photo'),
                          ),
                          if (selectedTransactionImages.isNotEmpty) ...[
                            const SizedBox(width: 10),
                            ...selectedTransactionImages
                                .asMap()
                                .entries
                                .map((entry) {
                              final index = entry.key;
                              final imageFile = entry.value;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8.0),
                                child: Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.file(
                                        imageFile,
                                        width: 52,
                                        height: 52,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    Positioned(
                                      top: 0,
                                      right: 0,
                                      child: GestureDetector(
                                        onTap: () {
                                          setStateDialog(() {
                                            selectedTransactionImages
                                                .removeAt(index);
                                          });
                                        },
                                        child: Container(
                                          decoration: const BoxDecoration(
                                            color: AppColors.due,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.close,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Send bill on WhatsApp option
                  CheckboxListTile(
                    value: sendOnWhatsApp,
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    activeColor: const Color(0xFF25D366),
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text(
                      'Send bill on WhatsApp',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                    onChanged: (val) {
                      setStateDialog(() {
                        sendOnWhatsApp = val ?? false;
                      });
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(t.cancel,
                    style: TextStyle(color: AppColors.textHint)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () async {
                  final amount = double.tryParse(amountController.text) ?? 0.0;
                  if (amount > 0) {
                    final imagePathsString = selectedTransactionImages
                        .isNotEmpty
                        ? selectedTransactionImages.map((e) => e.path).join(',')
                        : null;
                    final noteText = noteController.text.trim();
                    final ledgerProvider = Provider.of<LedgerProvider>(
                      context,
                      listen: false,
                    );

                    await ledgerProvider.addTransaction(
                      customer.id,
                      amount,
                      isCredit,
                      noteText,
                      imagePath: imagePathsString,
                    );
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);

                    if (sendOnWhatsApp) {
                      final updatedDue = await ledgerProvider.getCustomerDue(
                        customer.id,
                      );
                      final billMessage = StringBuffer()
                        ..writeln('Assalam-o-Alaikum ${customer.name},')
                        ..writeln(
                          '${isCredit ? t.gaveCredit : t.gotPaid}: ${t.currency(amount)}',
                        )
                        ..writeln('${t.currentBalance}: ${t.currency(updatedDue)}');
                      if (noteText.isNotEmpty) {
                        billMessage.writeln('${t.noteDetails}: $noteText');
                      }

                      await WhatsAppHelper.sendBill(
                        phone: customer.phone,
                        message: billMessage.toString().trim(),
                      );
                    }
                  }
                },
                child: Text(t.save),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<LedgerProvider>(context);
    final t = Provider.of<LanguageProvider>(context).localizations;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          customer.name,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primaryDark,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            tooltip: 'Send WhatsApp Reminder',
            icon: const Icon(Icons.chat_outlined, color: Colors.white),
            onPressed: () async {
              final due = await provider.getCustomerDue(customer.id);
              final reminder = 'Assalam-o-Alaikum ${customer.name},\n'
                  '${t.currentBalance}: ${t.currency(due)}';
              await WhatsAppHelper.sendBill(
                phone: customer.phone,
                message: reminder,
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Gradient balance header
          FutureBuilder<double>(
            future: provider.getCustomerDue(customer.id),
            builder: (context, snapshot) {
              final due = snapshot.data ?? 0.0;
              final bool hasDue = due > 0;
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 22),
                decoration: const BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(28),
                    bottomRight: Radius.circular(28),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.currentBalance,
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
                              t.currency(due),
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
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        hasDue ? 'Due' : 'Clear',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: hasDue ? AppColors.due : AppColors.clear,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: StreamBuilder<List<Transaction>>(
              stream: provider.watchTransactions(customer.id),
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.08),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.receipt_long_outlined,
                              size: 44, color: AppColors.primary),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          t.noTransactions,
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  );
                }
                final transactions = snapshot.data!;
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  itemCount: transactions.length,
                  itemBuilder: (context, index) {
                    final tx = transactions[index];
                    return TransactionAccordionTile(tx: tx, t: t);
                  },
                );
              },
            ),
          ),
          // Bottom action bar
          Container(
            decoration: BoxDecoration(
              color: AppColors.card,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 12,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.due,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () => _showAddDialog(context, true),
                        icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                        label: Text(t.gaveCredit,
                            style:
                            const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.clear,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () => _showAddDialog(context, false),
                        icon:
                        const Icon(Icons.arrow_downward_rounded, size: 18),
                        label: Text(t.gotPaid,
                            style:
                            const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}