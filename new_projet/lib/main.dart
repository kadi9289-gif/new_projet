import 'package:flutter/material.dart';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Contacts',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const ContactsPage(),
    );
  }
}

class Contact {
  Contact({
    required this.id,
    required this.nom,
    required this.telephone,
    required this.email,
  });

  final String id;
  final String nom;
  final String telephone;
  final String email;

  Map<String, dynamic> toJson() => {
        'id': id,
        'nom': nom,
        'telephone': telephone,
        'email': email,
      };

  static Contact fromJson(Map<String, dynamic> json) => Contact(
        id: (json['id'] as String?) ?? '',
        nom: (json['nom'] as String?) ?? '',
        telephone: (json['telephone'] as String?) ?? '',
        email: (json['email'] as String?) ?? '',
      );
}

class ContactsPage extends StatefulWidget {
  const ContactsPage({super.key});

  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  static const _storageKey = 'contacts_v1';

  bool _loading = true;
  List<Contact> _contacts = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.trim().isEmpty) {
      _contacts = _fakeContacts();
      await _save();
      setState(() {
        _loading = false;
      });
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        _contacts = decoded
            .whereType<Map>()
            .map((m) => Contact.fromJson(Map<String, dynamic>.from(m)))
            .toList();
      } else {
        _contacts = _fakeContacts();
        await _save();
      }
    } catch (_) {
      _contacts = _fakeContacts();
      await _save();
    }

    setState(() {
      _loading = false;
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(_contacts.map((c) => c.toJson()).toList());
    await prefs.setString(_storageKey, raw);
  }

  List<Contact> _fakeContacts() => [
        Contact(
          id: '1',
          nom: 'Alice Martin',
          telephone: '06 12 34 56 78',
          email: 'alice.martin@example.com',
        ),
        Contact(
          id: '2',
          nom: 'Yanis Benali',
          telephone: '07 98 76 54 32',
          email: 'yanis.benali@example.com',
        ),
        Contact(
          id: '3',
          nom: 'Chloé Durand',
          telephone: '06 45 67 89 10',
          email: 'chloe.durand@example.com',
        ),
        Contact(
          id: '4',
          nom: 'Mehdi El Amrani',
          telephone: '07 11 22 33 44',
          email: 'mehdi.elamrani@example.com',
        ),
      ];

  String _initials(String nom) {
    final parts = nom.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final letters =
        parts.take(2).map((p) => p.substring(0, 1).toUpperCase());
    final res = letters.join();
    return res.isEmpty ? '?' : res;
  }

  Future<void> _addContact() async {
    final created = await Navigator.of(context).push<Contact>(
      MaterialPageRoute(builder: (_) => const ContactFormPage()),
    );
    if (created == null) return;

    setState(() {
      _contacts = [created, ..._contacts];
    });
    await _save();
  }

  Future<void> _editContact(Contact contact) async {
    final updated = await Navigator.of(context).push<Contact>(
      MaterialPageRoute(builder: (_) => ContactFormPage(initial: contact)),
    );
    if (updated == null) return;

    setState(() {
      _contacts = _contacts.map((c) => c.id == updated.id ? updated : c).toList();
    });
    await _save();
  }

  Future<void> _deleteContact(Contact contact) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ce contact ?'),
        content: Text('“${contact.nom}” sera supprimé définitivement.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    setState(() {
      _contacts = _contacts.where((c) => c.id != contact.id).toList();
    });
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Contacts'),
        actions: [
          IconButton(
            tooltip: 'Réinitialiser les faux contacts',
            onPressed: () async {
              setState(() {
                _contacts = _fakeContacts();
              });
              await _save();
            },
            icon: const Icon(Icons.restart_alt),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _contacts.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Aucun contact.'),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _addContact,
                        icon: const Icon(Icons.person_add),
                        label: const Text('Ajouter un contact'),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: _contacts.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final c = _contacts[index];
                    return Dismissible(
                      key: ValueKey(c.id),
                      direction: DismissDirection.endToStart,
                      confirmDismiss: (_) async {
                        await _deleteContact(c);
                        return false; // on gère nous-mêmes la suppression
                      },
                      background: Container(
                        color: Theme.of(context).colorScheme.error,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 16),
                        child: Icon(
                          Icons.delete,
                          color: Theme.of(context).colorScheme.onError,
                        ),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(_initials(c.nom)),
                        ),
                        title: Text(
                          c.nom,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text('${c.telephone}\n${c.email}'),
                        isThreeLine: true,
                        onTap: () => _editContact(c),
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            IconButton(
                              tooltip: 'Modifier',
                              onPressed: () => _editContact(c),
                              icon: const Icon(Icons.edit),
                            ),
                            IconButton(
                              tooltip: 'Supprimer',
                              onPressed: () => _deleteContact(c),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addContact,
        tooltip: 'Ajouter',
        child: const Icon(Icons.person_add),
      ),
    );
  }
}

class ContactFormPage extends StatefulWidget {
  const ContactFormPage({super.key, this.initial});

  final Contact? initial;

  @override
  State<ContactFormPage> createState() => _ContactFormPageState();
}

class _ContactFormPageState extends State<ContactFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nomCtrl;
  late final TextEditingController _telCtrl;
  late final TextEditingController _emailCtrl;

  @override
  void initState() {
    super.initState();
    _nomCtrl = TextEditingController(text: widget.initial?.nom ?? '');
    _telCtrl = TextEditingController(text: widget.initial?.telephone ?? '');
    _emailCtrl = TextEditingController(text: widget.initial?.email ?? '');
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _telCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  String? _required(String? v, String label) {
    if (v == null || v.trim().isEmpty) return '$label est obligatoire';
    return null;
  }

  String? _emailValidator(String? v) {
    final base = _required(v, 'Email');
    if (base != null) return base;
    final value = v!.trim();
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
    return ok ? null : 'Email invalide';
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final id = widget.initial?.id ?? DateTime.now().microsecondsSinceEpoch.toString();
    final contact = Contact(
      id: id,
      nom: _nomCtrl.text.trim(),
      telephone: _telCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
    );
    Navigator.of(context).pop(contact);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initial != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Modifier' : 'Ajouter'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _nomCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nom',
                    prefixIcon: Icon(Icons.person),
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.next,
                  validator: (v) => _required(v, 'Nom'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _telCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Téléphone',
                    prefixIcon: Icon(Icons.phone),
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  validator: (v) => _required(v, 'Téléphone'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email),
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  validator: _emailValidator,
                  onFieldSubmitted: (_) => _submit(),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.save),
                    label: Text(isEdit ? 'Enregistrer' : 'Ajouter'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
