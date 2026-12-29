import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/expense.dart';
import '../providers/trip_provider.dart';
import '../services/trip_calculator.dart';
import '../theme/app_theme.dart';

class ExpenseFormScreen extends StatefulWidget {
  final int tripId;
  final Expense? existingExpense;

  const ExpenseFormScreen({
    super.key,
    required this.tripId,
    this.existingExpense,
  });

  bool get isEditing => existingExpense != null;

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late String _selectedCategory;
  bool _isSaving = false;
  String? _formError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingExpense;
    _selectedCategory = existing?.category ?? ExpenseCategories.akomodasi;
    _amountController = TextEditingController(
      text: existing != null ? existing.amount.toString() : '',
    );
    _noteController = TextEditingController(text: existing?.note ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _formError = null);
    if (!_formKey.currentState!.validate()) return;

    final amount = TripCalculator.parsePositiveRupiah(_amountController.text);
    if (amount == null) {
      setState(() {
        _formError =
            'Nominal pengeluaran harus berupa angka lebih besar dari Rp0.';
      });
      return;
    }

    setState(() => _isSaving = true);
    final error = await context.read<TripProvider>().saveExpense(
      id: widget.existingExpense?.id,
      tripId: widget.tripId,
      category: _selectedCategory,
      amount: amount,
      note: _noteController.text.trim(),
      createdAt: widget.existingExpense?.createdAt,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (error != null) {
      setState(() => _formError = error);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isEditing
              ? 'Pengeluaran berhasil diperbarui.'
              : 'Pengeluaran berhasil dicatat.',
        ),
      ),
    );
    Navigator.of(context).pop(true);
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case ExpenseCategories.transportasi:
        return Icons.directions_car_outlined;
      case ExpenseCategories.akomodasi:
        return Icons.hotel_outlined;
      case ExpenseCategories.konsumsi:
        return Icons.restaurant_outlined;
      case ExpenseCategories.tiketWisata:
        return Icons.confirmation_number_outlined;
      case ExpenseCategories.belanja:
        return Icons.shopping_bag_outlined;
      default:
        return Icons.receipt_long_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final participantCount =
        context.watch<TripProvider>().participants.length.clamp(1, 999);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Ubah Pengeluaran' : 'Catat Pengeluaran',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_formError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colors.error.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: colors.onErrorContainer,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _formError!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                // Hero Currency Input Card sesuai desain FigCraft
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                    child: Column(
                      children: [
                        Text(
                          'Nominal pengeluaran (IDR)',
                          style: theme.textTheme.labelMedium,
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _amountController,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          textAlign: TextAlign.center,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: colors.primary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                          decoration: InputDecoration(
                            labelText: 'Nominal Pengeluaran (IDR)',
                            floatingLabelBehavior: FloatingLabelBehavior.never,
                            hintText: 'Contoh: 250000',
                            prefixText: 'Rp ',
                            prefixStyle: theme.textTheme.headlineMedium
                                ?.copyWith(
                              color: colors.primary,
                              fontFamily: AppTheme.headingFont,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Nominal pengeluaran wajib diisi.';
                            }
                            final parsed =
                                TripCalculator.parsePositiveRupiah(value);
                            if (parsed == null) {
                              return 'Nominal harus berupa angka lebih besar dari Rp0.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Minimal Rp1 · otomatis membagi biaya ke $participantCount peserta',
                          style: theme.textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text('Kategori pengeluaran', style: theme.textTheme.titleSmall),
                const SizedBox(height: 10),
                // Grid 2x3 kategori pengeluaran perjalanan
                GridView.count(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.25,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: ExpenseCategories.all.map((category) {
                    final selected = _selectedCategory == category;
                    return Semantics(
                      button: true,
                      selected: selected,
                      label: 'Kategori $category',
                      child: Material(
                        color: selected ? colors.primary : colors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: selected
                                ? colors.primary
                                : colors.outlineVariant,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () =>
                              setState(() => _selectedCategory = category),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 8,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _categoryIcon(category),
                                  size: 20,
                                  color: selected
                                      ? colors.onPrimary
                                      : colors.onSurfaceVariant,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  category,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: selected
                                        ? colors.onPrimary
                                        : colors.onSurface,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _noteController,
                  maxLines: 3,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (Opsional)',
                    hintText: 'Contoh: Penginapan 2 malam termasuk sarapan',
                    alignLabelWithHint: true,
                    prefixIcon: Icon(Icons.notes_outlined),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _isSaving ? null : _submit,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check),
                  label: Text(
                    widget.isEditing
                        ? 'Simpan Perubahan'
                        : 'Simpan Pengeluaran',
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
