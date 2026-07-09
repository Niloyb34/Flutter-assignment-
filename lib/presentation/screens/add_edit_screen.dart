import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/model/product_model.dart';
import '../../providers/product_provider.dart';

/// Requirement 5: CRUD Operations - shared form for both Add and Edit.
/// Pass an existing [product] to edit it, or leave null to create a new one.
class AddEditScreen extends StatefulWidget {
  final Product? product;

  const AddEditScreen({super.key, this.product});

  bool get isEditing => product != null;

  @override
  State<AddEditScreen> createState() => _AddEditScreenState();
}

class _AddEditScreenState extends State<AddEditScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _categoryCtrl;
  late final TextEditingController _imageCtrl;
  late final TextEditingController _descriptionCtrl;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _titleCtrl = TextEditingController(text: p?.title ?? '');
    _priceCtrl = TextEditingController(text: p?.price.toString() ?? '');
    _categoryCtrl = TextEditingController(text: p?.category ?? '');
    _imageCtrl = TextEditingController(text: p?.image ?? '');
    _descriptionCtrl = TextEditingController(text: p?.description ?? '');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _priceCtrl.dispose();
    _categoryCtrl.dispose();
    _imageCtrl.dispose();
    _descriptionCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final provider = context.read<ProductProvider>();
    final price = double.tryParse(_priceCtrl.text.trim()) ?? 0;

    try {
      if (widget.isEditing) {
        final updated = widget.product!.copyWith(
          title: _titleCtrl.text.trim(),
          price: price,
          category: _categoryCtrl.text.trim(),
          image: _imageCtrl.text.trim(),
          description: _descriptionCtrl.text.trim(),
        );
        await provider.updateProduct(updated);
      } else {
        final newProduct = Product(
          id: 0, // overwritten by repository
          title: _titleCtrl.text.trim(),
          price: price,
          category: _categoryCtrl.text.trim(),
          image: _imageCtrl.text.trim(),
          description: _descriptionCtrl.text.trim(),
        );
        await provider.addProduct(newProduct);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isEditing
              ? 'Product updated'
              : 'Product added'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Product' : 'Add Product'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Title is required' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _priceCtrl,
              decoration: const InputDecoration(labelText: 'Price (USD)'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Price is required';
                final n = double.tryParse(v.trim());
                if (n == null || n < 0) return 'Enter a valid price';
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _categoryCtrl,
              decoration: const InputDecoration(labelText: 'Category'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Category is required' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _imageCtrl,
              decoration: const InputDecoration(
                labelText: 'Image URL',
                hintText: 'https://...',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descriptionCtrl,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 4,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(widget.isEditing ? 'Save Changes' : 'Add Product'),
            ),
          ],
        ),
      ),
    );
  }
}
