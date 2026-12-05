import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../data/models/driver.dart';
import '../../../core/widgets/page_header.dart';
import '../view_models/driver_form_view_model.dart';

/// Screen for registering a new fleet driver or editing an existing one.
class DriverFormScreen extends StatefulWidget {
  final String? driverId;
  final DriverFormViewModel viewModel;

  const DriverFormScreen({
    super.key,
    this.driverId,
    required this.viewModel,
  });

  bool get isEditing => driverId != null;

  @override
  State<DriverFormScreen> createState() => _DriverFormScreenState();
}

class _DriverFormScreenState extends State<DriverFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _licenseNumberController = TextEditingController();
  final _licenseExpiryController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime? _selectedExpiry;

  DriverFormViewModel get _viewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();
    if (widget.isEditing) _loadExisting();
  }

  Future<void> _loadExisting() async {
    final d = await _viewModel.loadDriver(widget.driverId);
    if (!mounted || d == null) return;
    _nameController.text = d.name;
    _phoneController.text = d.phone;
    _licenseNumberController.text = d.licenseNumber;
    _notesController.text = d.notes ?? '';
    setState(() {
      _selectedExpiry = d.licenseExpiry;
      _licenseExpiryController.text = Driver.formatDate(d.licenseExpiry);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _licenseNumberController.dispose();
    _licenseExpiryController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final initial = _selectedExpiry ?? now.add(const Duration(days: 365));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1990),
      lastDate: DateTime(now.year + 30),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedExpiry = picked;
      _licenseExpiryController.text = Driver.formatDate(picked);
    });
  }

  Future<void> _saveDriver() async {
    _viewModel.clearErrors();
    if (!_formKey.currentState!.validate()) return;

    final notesText = _notesController.text.trim();
    final driver = Driver(
      id: widget.isEditing ? (int.tryParse(widget.driverId!) ?? 0) : 0,
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      licenseNumber: _licenseNumberController.text.trim(),
      licenseExpiry: _selectedExpiry!,
      notes: notesText.isEmpty ? null : notesText,
    );

    final saved = await _viewModel.saveDriver(
      isEditing: widget.isEditing,
      driver: driver,
    );

    if (!mounted) return;

    if (saved != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditing
                ? 'Driver "${saved.name}" updated successfully'
                : 'Driver "${saved.name}" registered successfully',
          ),
          backgroundColor: AppTheme.deepBlue,
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.go('/drivers');
      return;
    }

    if (_viewModel.serverErrors.isNotEmpty) {
      _formKey.currentState!.validate();
    }
  }

  Widget _field({
    required TextEditingController controller,
    required String fieldKey,
    required String label,
    required String hint,
    required IconData icon,
    required String requiredMessage,
    int? maxLength,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_viewModel.isSaving,
      maxLength: maxLength,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20),
        counterText: '',
      ),
      validator: (val) {
        if (val == null || val.trim().isEmpty) return requiredMessage;
        return _viewModel.serverErrors[fieldKey];
      },
    );
  }

  /// Row on wide screens, column on narrow ones.
  Widget _responsiveRow(List<Widget> fields, double breakpoint) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth > breakpoint;
        final children = <Widget>[];
        for (var i = 0; i < fields.length; i++) {
          if (i > 0) {
            children.add(
              isDesktop
                  ? const SizedBox(width: 20)
                  : const SizedBox(height: 18),
            );
          }
          children.add(isDesktop ? Expanded(child: fields[i]) : fields[i]);
        }
        return isDesktop
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              )
            : Column(children: children);
      },
    );
  }

  Widget _errorBanner(String message) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.errorRed.withValues(alpha: 0.08),
        border: Border.all(color: AppTheme.errorRed.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, size: 20, color: AppTheme.errorRed),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 13, color: AppTheme.errorRed),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_viewModel.isLoadingExisting) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_viewModel.loadError != null) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            _errorBanner(_viewModel.loadError!),
            OutlinedButton.icon(
              onPressed: _loadExisting,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Driver Information',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.deepBlue,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'All fields marked with an asterisk (*) are mandatory.',
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 24),

            if (_viewModel.formError != null) _errorBanner(_viewModel.formError!),

            _responsiveRow([
              _field(
                controller: _nameController,
                fieldKey: 'name',
                label: 'Full Name *',
                hint: 'e.g. Jane Doe',
                icon: Icons.person_outline,
                requiredMessage: 'Please enter the driver name',
                maxLength: 100,
              ),
              _field(
                controller: _phoneController,
                fieldKey: 'phone',
                label: 'Phone Number *',
                hint: 'e.g. +1-555-0101',
                icon: Icons.phone_outlined,
                requiredMessage: 'Please enter a phone number',
                maxLength: 30,
              ),
            ], 600),
            const SizedBox(height: 18),

            _responsiveRow([
              _field(
                controller: _licenseNumberController,
                fieldKey: 'licenseNumber',
                label: 'License Number *',
                hint: 'e.g. DL-10492',
                icon: Icons.badge_outlined,
                requiredMessage: 'Please enter the license number',
                maxLength: 50,
              ),
              TextFormField(
                controller: _licenseExpiryController,
                readOnly: true,
                enabled: !_viewModel.isSaving,
                onTap: _viewModel.isSaving ? null : _pickExpiryDate,
                decoration: const InputDecoration(
                  labelText: 'License Expiry *',
                  hintText: 'YYYY-MM-DD',
                  prefixIcon: Icon(Icons.calendar_today_outlined, size: 20),
                ),
                validator: (_) {
                  if (_selectedExpiry == null) {
                    return 'Please select a license expiry date';
                  }
                  return _viewModel.serverErrors['licenseExpiry'];
                },
              ),
            ], 600),
            const SizedBox(height: 18),

            TextFormField(
              controller: _notesController,
              enabled: !_viewModel.isSaving,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Notes',
                hintText: 'Optional notes (certifications, shift preferences, etc.)',
                prefixIcon: Icon(Icons.notes_outlined, size: 20),
                alignLabelWithHint: true,
              ),
              validator: (_) => _viewModel.serverErrors['notes'],
            ),
            const SizedBox(height: 36),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed:
                      _viewModel.isSaving ? null : () => context.go('/drivers'),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 16),
                FilledButton.icon(
                  onPressed: _viewModel.isSaving ? null : _saveDriver,
                  icon: _viewModel.isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check, size: 18),
                  label: Text(
                    widget.isEditing ? 'Save Changes' : 'Add Driver',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titleText = widget.isEditing ? 'Edit Driver' : 'Add Driver';
    final subtitleText = widget.isEditing
        ? 'Update driver contact details and license information.'
        : 'Enter driver details to add them to the fleet directory.';

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: titleText,
                subtitle: subtitleText,
                onBack: () => context.go('/drivers'),
              ),
              Card(child: _buildBody()),
            ],
          ),
        );
      },
    );
  }
}

