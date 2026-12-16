import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:provider/provider.dart';

import '../Provider/ledger.dart';

class ImportContactsScreen extends StatefulWidget {
  const ImportContactsScreen({super.key});

  @override
  State<ImportContactsScreen> createState() => _ImportContactsScreenState();
}

class _ImportContactsScreenState extends State<ImportContactsScreen> {
  List<Contact> _contacts = [];
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchContacts();
  }

  Future<void> _fetchContacts() async {
    try {
      // Request permission to read contacts
      bool granted = await FlutterContacts.requestPermission(readonly: true);
      if (!granted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Permission denied to access contacts.';
        });
        return;
      }

      // Fetch contacts with phone numbers included
      List<Contact> contacts = await FlutterContacts.getContacts(
        withProperties: true,
        withPhoto: false,
      );

      setState(() {
        _contacts = contacts;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to load contacts: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Phone Contact'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(
            _errorMessage,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red, fontSize: 16),
          ),
        ),
      )
          : _contacts.isEmpty
          ? const Center(child: Text('No contacts found on device.'))
          : ListView.builder(
        itemCount: _contacts.length,
        itemBuilder: (context, index) {
          final contact = _contacts[index];
          final phoneNumber = contact.phones.isNotEmpty
              ? contact.phones.first.number
              : 'No phone number';

          return ListTile(
            leading: CircleAvatar(
              child: Text(
                contact.displayName.isNotEmpty
                    ? contact.displayName[0].toUpperCase()
                    : '?',
              ),
            ),
            title: Text(contact.displayName),
            subtitle: Text(phoneNumber),
            onTap: () {
              if (contact.phones.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('This contact has no phone number.'),
                  ),
                );
                return;
              }

              // Automatically add the customer to your database
              final name = contact.displayName;
              final phone = contact.phones.first.number;

              Provider.of<LedgerProvider>(context, listen: false)
                  .addCustomer(name, phone, '', '');

              // Pop back to HomeScreen and show success message
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Added $name to your ledger!'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}